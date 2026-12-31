#!/usr/bin/env bash
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"

case "$#:${1:-}" in
  0:) read_only=0 ;;
  1:--read-only) read_only=1 ;;
  *) infra_blocked 'Cách dùng: verify-infra.sh [--read-only]' ;;
esac
if [[ "${MOMENT_VERIFY_TIMED:-}" != 1 ]]; then
  for bin in timeout python3 jq curl ss; do
    command -v "$bin" >/dev/null || infra_blocked "Thiếu $bin."
  done
  # Compose exec -T can otherwise read the interactive terminal from timeout's background group.
  MOMENT_VERIFY_TIMED=1 timeout --kill-after=100s 300s "$ROOT/scripts/verify-infra.sh" "$@" </dev/null || {
    code=$?
    if [[ "$code" == 124 || "$code" == 137 ]]; then echo 'FAILED — Quá thời hạn xác thực.' >&2; fi
    exit "$code"
  }
  exit 0
fi
unset MOMENT_VERIFY_TIMED

infra_init
infra_check_secrets
WEB="http://localhost:$CADDY_PORT"
EDITOR="http://localhost:$N8N_PORT"
restore_service=''
test_id=00
finish_checks() {
  local result=$?
  trap - EXIT
  if [[ -n "$restore_service" ]]; then
    echo "Đang khôi phục $restore_service sau kiểm tra."
    timeout 95s docker compose --project-name moment --env-file "$ENV_FILE" -f "$COMPOSE_FILE" \
      start --wait --wait-timeout 85 "$restore_service" || result=1
  fi
  if ((result)); then printf 'FAILED — TEST %s\n' "$test_id" >&2; fi
  exit "$result"
}
trap finish_checks EXIT
trap 'exit 130' INT TERM HUP

pass() { printf 'TEST %s PASSED — %s\n' "$test_id" "$1"; }
fetch() { curl --noproxy '*' --connect-timeout 3 --max-time 10 -fsS "$1"; }
status() { curl --noproxy '*' --connect-timeout 3 --max-time 10 -sS -o /dev/null -w '%{http_code}' "$1"; }
container_id() { infra_compose ps --quiet --all "$1"; }
healthy() {
  [[ "$(docker inspect -f '{{.State.Health.Status}}' "$(container_id "$1")")" == healthy ]]
}
volume_at() {
  docker inspect -f '{{json .Mounts}}' "$(container_id "$1")" |
    jq -e --arg name "$2" --arg dst "$3" 'any(.[]; .Type=="volume" and .Name==$name and .Destination==$dst and .RW)' >/dev/null
}
app_query() {
  infra_compose exec -T postgres sh -ec '
    export PGPASSWORD="$(cat /run/secrets/app_password)"
    exec psql -XAtw -v ON_ERROR_STOP=1 -h 127.0.0.1 -U "$MOMENT_DB_USER" -d "$POSTGRES_DB"
  '
}
db_marker() {
  app_query <<'SQL'
SELECT shobj_description(oid,'pg_authid') FROM pg_roles WHERE rolname=current_user;
SQL
}
sqlite_marker() {
  infra_compose exec -T n8n node -e '
    const fs = require("fs"), dir = "/home/node/.n8n/";
    const db = dir + "database.sqlite";
    const header = Buffer.alloc(16);
    fs.readSync(fs.openSync(db, "r"), header, 0, 16, 0);
    if (header.toString() !== "SQLite format 3\0") process.exit(1);
    try {
      const config = JSON.parse(fs.readFileSync(dir + "config"));
      if (config.encryptionKey !== fs.readFileSync("/run/secrets/n8n_key","utf8").trim()) process.exit(1);
    } catch {
      process.exit(1);
    }
    console.log(fs.statSync(db).ino);
  '
}
health_json() {
  python3 -c '
import datetime,json,sys,time
obj=json.load(sys.stdin)
iso=obj.pop("timestamp")
version=json.load(open("backend/package.json"))["version"]
stamp=datetime.datetime.fromisoformat(iso.replace("Z","+00:00"))
if not (obj==dict(status="ok",service=sys.argv[1],version=version) and iso.endswith("Z") and abs(time.time()-stamp.timestamp())<30):
    sys.exit(1)
' "$APP_NAME"
}
public_health() {
  [[ "$(status "$WEB/api/health")" == 200 ]]
  fetch "$WEB/api/health" | health_json
}
ready_n8n() {
  for path in healthz healthz/readiness; do
    [[ "$(status "$EDITOR/$path")" == 200 ]]
    fetch "$EDITOR/$path" | jq -e '.status=="ok"' >/dev/null
  done
}

dev_ports=()
for path in 3000/api/health 5173/; do
  if [[ "$(status "http://localhost:$path" 2>/dev/null || true)" == 200 ]]; then dev_ports+=("$path"); fi
done
nginx_before="$(systemctl show nginx --property MainPID --value 2>/dev/null || true)"
http_before="$(status http://localhost:80/ 2>/dev/null || true)"

test_id=01
healthy postgres
volume_at postgres moment_postgres_data /var/lib/postgresql/data
infra_compose exec -T postgres sh -ec 'pg_isready -h 127.0.0.1 -U "$MOMENT_DB_USER" -d "$POSTGRES_DB"'
pass 'PostgreSQL và volume'
test_id=02
pg_state="$(app_query <<'SQL'
SELECT current_database(), current_user, 1, current_setting('TimeZone'), current_setting('server_encoding'),
       current_setting('server_version_num')::int / 10000,
       has_schema_privilege('public','USAGE'), has_schema_privilege('public','CREATE'),
       has_database_privilege(current_database(),'CREATE'), has_database_privilege(current_database(),'TEMP'),
       rolsuper OR rolcreatedb OR rolcreaterole OR rolreplication OR rolbypassrls
FROM pg_roles WHERE rolname=current_user;
SQL
)"
[[ "$pg_state" == "$POSTGRES_DB|$MOMENT_DB_USER|1|UTC|UTF8|17|t|f|f|f|f" ]]
pass 'Login TCP, SELECT 1, role runtime, PostgreSQL 17, UTC, UTF8'
test_id=03
healthy backend
infra_compose exec -T backend node -e '
  const fs=require("fs");
  if (process.getuid()===0 || process.versions.node.split(".")[0]!=="24" ||
      !fs.existsSync("dist/main.js") || ["node_modules/typescript","node_modules/jest",".env"].some(p=>fs.existsSync(p))) process.exit(1)'
pass 'Node 24, dist/main.js, non-root'
test_id=04
infra_compose exec -T n8n node -e '
  fetch("http://backend:3000/api/health",{signal:AbortSignal.timeout(5000)}).then(async r=>{
    if(r.status!==200) process.exit(1); console.log(await r.text())
  })' | health_json
pass 'n8n → backend qua DNS Docker'
test_id=05
healthy caddy
infra_compose exec -T caddy caddy validate --config /etc/caddy/Caddyfile >/dev/null 2>&1
[[ "$(status "$WEB/")" == 200 ]]
fetch "$WEB/" | cmp -s - frontend/build/web/index.html
fetch "$WEB/preview/moment" | cmp -s - frontend/build/web/index.html
pass 'Caddy, Flutter Web và SPA fallback'
test_id=06
public_health
pass 'Health JSON qua Caddy'
test_id=07
for file in flutter_bootstrap.js main.dart.js manifest.json assets/AssetManifest.bin.json assets/fonts/MaterialIcons-Regular.otf; do
  fetch "$WEB/$file" | cmp -s - "frontend/build/web/$file"
done
[[ "$(status "$WEB/assets/missing.js")" == 404 ]]
pass 'Năm asset đúng nội dung, asset thiếu trả 404'
test_id=08
for path in api api/unknown api/health/unknown api/v1/unknown; do
  [[ "$(status "$WEB/$path")" == 404 ]]
done
pass 'API không tồn tại trả 404'
test_id=09
for path in api/internal api/internal/test internal internal/v1/test .env .git/config private/photo storage/a private-media/a files/private/a admin n8n/ rest/settings healthz webhook/test; do
  [[ "$(status "$WEB/$path")" == 404 ]]
done
pass 'API nội bộ, file riêng, quản trị và n8n đều bị chặn'
test_id=10
healthy n8n
[[ "$(status "$EDITOR/")" == 200 ]]
fetch "$EDITOR/" | grep -i '<title>.*n8n' >/dev/null
pass 'Editor n8n'
test_id=11
ready_n8n
pass 'n8n liveness và readiness'
test_id=12
for spec in 'backend:moment_automation,moment_data,moment_edge' 'caddy:moment_edge' 'postgres:moment_data' 'n8n:moment_automation'; do
  actual="$(docker inspect -f '{{json .NetworkSettings.Networks}}' "$(container_id "${spec%%:*}")" | jq -r 'keys|join(",")')"
  [[ "$actual" == "${spec#*:}" ]]
done
infra_compose exec -T backend node -e '
  const net = require("node:net");
  const socket = net.connect(5432,"postgres",()=>socket.end());
  socket.setTimeout(4000,()=>process.exit(1));
  fetch("http://n8n:5678/healthz/readiness",{signal:AbortSignal.timeout(5000)})
    .then(r=>{if(r.status!==200) process.exit(1)})'
[[ "$(docker network inspect -f '{{.Internal}}' moment_automation)" == false ]]
pass 'Đúng ba mạng, DNS backend → PostgreSQL và n8n'
test_id=13
marker="$(db_marker)"
[[ "$marker" == "Moment runtime "* ]]
if ((read_only)); then
  echo 'TEST 13 SKIPPED — Đã kiểm tra dấu role, bỏ qua restart PostgreSQL.'
else
  restore_service=postgres
  infra_compose restart postgres
  infra_compose start --wait --wait-timeout 60 postgres
  restore_service=''
  [[ "$(db_marker)" == "$marker" ]]
  pass 'Dấu nhận biết của role giữ nguyên sau restart PostgreSQL'
fi
test_id=14
volume_at n8n moment_n8n_data /home/node/.n8n
sqlite="$(sqlite_marker)"
[[ -n "$sqlite" ]]
if ((read_only)); then
  echo 'TEST 14 SKIPPED — Đã kiểm tra volume, SQLite và khóa, bỏ qua restart n8n.'
  echo 'TEST 15 SKIPPED — Giữ n8n hoạt động.'
else
  restore_service=n8n
  infra_compose restart n8n
  infra_compose start --wait --wait-timeout 85 n8n
  [[ "$(sqlite_marker)" == "$sqlite" ]]
  pass 'SQLite, inode và khóa n8n giữ nguyên sau restart'
  test_id=15
  infra_compose stop n8n
  [[ "$(docker inspect -f '{{.State.Running}}' "$(container_id n8n)")" == false ]]
  public_health
  infra_compose start --wait --wait-timeout 85 n8n
  ready_n8n
  restore_service=''
  pass 'Backend vẫn trả 200 khi n8n dừng, n8n đã sẵn sàng lại'
fi
test_id=16
if ((${#dev_ports[@]})); then
  for path in "${dev_ports[@]}"; do [[ "$(status "http://localhost:$path")" == 200 ]]; done
  pass "Giữ dịch vụ dev ban đầu (${dev_ports[*]})"
else
  echo 'TEST 16 SKIPPED — Không có dịch vụ dev trước khi kiểm tra.'
fi
test_id=17
if [[ -n "$nginx_before" && "$nginx_before" != 0 ]]; then
  [[ "$(systemctl show nginx --property MainPID --value)" == "$nginx_before" ]]
  [[ "$(status http://localhost:80/)" == "$http_before" ]]
  pass 'PID Nginx và phản hồi cổng 80 không đổi'
else
  echo 'TEST 17 SKIPPED — Nginx không chạy trước khi kiểm tra.'
fi
test_id=18
git check-ignore -q infra/docker/.env
git check-ignore -q infra/docker/.env.volumes
git diff --check >/dev/null
git diff --cached --check >/dev/null
python3 - <<'PY'
from pathlib import Path
import re,subprocess
secrets=[line.split("=",1)[1].encode() for line in Path("infra/docker/.env").read_text().splitlines()
         if re.match(r"\w*(PASSWORD|KEY)=",line)]
def git(*args):
    return subprocess.check_output(['git',*args])
paths=git('ls-files','--cached','--others','--exclude-standard','-z').decode().split('\0')
unsafe=re.compile(r'(^|/)(\.env(?!\.example$)|\.npmrc$|\.n8n/|node_modules/|pgdata/|dist/|build/|coverage/|secrets/|credentials|uploads/|local\.properties$)|\.(pem|key|p12|crt|jks|keystore|log|apk|db|dump|sqlite.*)$')
pattern=re.compile(rb'-----BEGIN (?:[A-Z ]+ )?PRIVATE KEY-----|(?:gh[pousr]_|github_pat_|npm_)[a-zA-Z0-9_]{25,}|AKIA[A-Z0-9]{16}')
def check(blob):
    if any(s in blob for s in secrets) or pattern.search(blob):
        raise SystemExit('Phát hiện thông tin nhạy cảm. Kiểm tra cục bộ.')
for path in filter(None,paths):
    if unsafe.search(path): raise SystemExit('Phát hiện tên tệp runtime hoặc credential trong danh sách Git.')
    file=Path(path)
    if file.is_file() and not file.is_symlink(): check(file.read_bytes())
for path in git('diff','--cached','--name-only','--diff-filter=ACMR','-z').decode().split('\0'):
    if path: check(git('show',':'+path))
PY
pass 'Git bỏ qua .env và runtime, không thấy khóa cục bộ trong tệp dự kiến commit'
test_id=19
containers() { infra_compose ps --all --quiet | sort; }
before="$(containers)"
[[ "$(wc -l <<< "$before")" == 4 ]]
if ((read_only)); then
  echo 'TEST 19 SKIPPED — Không chạy up hoặc tạo lại container.'
else
  env_before="$(sha256sum "$ENV_FILE")"
  source "$ROOT/scripts/infra-up.sh"
  infra_up >/dev/null 2>&1
  [[ "$(containers)" == "$before" && "$(sha256sum "$ENV_FILE")" == "$env_before" ]]
  [[ "$(sqlite_marker)" == "$sqlite" && "$(db_marker)" == "$marker" ]]
  pass 'Chạy lại up giữ nguyên bốn ID, credential và dữ liệu'
fi
test_id=20
python3 - "$CADDY_PORT" "$POSTGRES_HOST_PORT" "$N8N_PORT" <<'PY'
from pathlib import Path
import json,re,subprocess,sys
secrets=[line.split("=",1)[1].encode() for line in Path("infra/docker/.env").read_text().splitlines()
         if re.match(r"\w*(PASSWORD|KEY)=",line)]
def docker(*args):
    p=subprocess.run(["docker",*args],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=20)
    if p.returncode: raise SystemExit("Docker không đọc được dữ liệu cho bước "+args[0])
    if any(secret in p.stdout for secret in secrets):
        raise SystemExit("Phát hiện khóa cục bộ trong đầu ra Docker ở bước "+args[0])
    return p.stdout
def check(ok,msg):
    if not ok: raise SystemExit(msg)
ports={"caddy":(8080,sys.argv[1]),"postgres":(5432,sys.argv[2]),"n8n":(5678,sys.argv[3])}
ids=docker("ps","--filter","label=com.docker.compose.project=moment","-q").decode().split()
check(len(ids)==4,"Cần bốn container đang chạy.")
for obj in json.loads(docker("inspect",*ids)):
    name=obj["Config"]["Labels"]["com.docker.compose.service"]
    h=obj["HostConfig"]
    docker("image","inspect",obj["Image"])
    docker("history","--no-trunc",obj["Image"])
    docker("logs",obj["Id"])
    check(obj["State"]["Health"]["Status"]=="healthy",name)
    check(not h["Privileged"] and h["NetworkMode"]!="host" and all("docker.sock" not in m["Source"] for m in obj["Mounts"]),name)
    check(h["Memory"]==(256 if name=="caddy" else 1024)*1024**2,name)
    check(h["LogConfig"]["Config"].get("max-size")=="10m" and h["LogConfig"]["Config"].get("max-file")=="3",name)
    check(h["RestartPolicy"]["Name"]=="on-failure" and h["RestartPolicy"]["MaximumRetryCount"]==3,name)
    expected={}
    if name in ports:
        inside,host=ports[name]
        expected={str(inside)+"/tcp":[dict(HostIp="127.0.0.1",HostPort=host)]}
    check((h["PortBindings"] or {})==expected,name)
    if name=="caddy":
        check(any(m["Destination"]=="/srv" and not m["RW"] for m in obj["Mounts"]),name)
PY
pass 'Metadata, history, log, port, RAM, restart policy và mount Web'
echo 'PASSED — Xác thực hạ tầng Moment.'
