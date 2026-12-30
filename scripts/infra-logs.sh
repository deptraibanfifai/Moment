#!/usr/bin/env bash
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"
infra_init
for service in "$@"; do
  case "$service" in
    postgres|backend|n8n|caddy) ;;
    *) infra_blocked 'Chọn postgres, backend, n8n hoặc caddy.' ;;
  esac
done
infra_compose logs --no-color --tail 100 "$@" 2>&1 | python3 -c '
import re, sys
with open("infra/docker/.env") as f:
    secrets = [s.strip().split("=",1)[1] for s in f if re.match(r"\w*(?:PASSWORD|KEY)=",s)]
for line in sys.stdin:
    for secret in secrets:
        line = line.replace(secret, "[ẩn]")
    # Khóa 32 byte do infra_create_env sinh có thể thuộc bản .env cũ.
    line = re.sub(r"(?i)[a-f0-9]{64}", "[ẩn]", line)
    if re.search(r"password|authorization|bearer |cookie|token|secret|credential|encryption.key|api[ _-]?key|webhook|://\S+:\S+@|[?&][\w.-]+=",line,re.I):
        line = "[đã ẩn dòng có thể chứa thông tin riêng]\n"
    print(line,end="")
'
