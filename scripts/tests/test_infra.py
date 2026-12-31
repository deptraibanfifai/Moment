"""Run with python3 scripts/tests/test_infra.py. No Docker daemon or real .env."""

import fcntl
import os
from pathlib import Path
import secrets
import shutil
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
UP = "./scripts/infra-up.sh"
CHECK = "source scripts/infra-common.sh; infra_init; infra_check_secrets"
WEB = "python3 scripts/infra-web.py"


class Infrastructure(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.front = self.root / "frontend"
        self.web = self.front / "build/web"
        self.stamp = self.front / "build/.moment-web.sha256"
        self.env = self.root / "infra/docker/.env"
        self.record = self.env.with_name(".env.volumes")
        self.original = self.root / "original"
        self.active = self.root / "active"
        self.active.touch()
        (self.root / ".fixture").touch()
        self.env.parent.mkdir(parents=True)
        shutil.copy(ROOT / ".gitignore", self.root)
        shutil.copytree(ROOT / "scripts", self.root / "scripts")
        shutil.copy(ROOT / "infra/docker/.env.example", self.env.parent)
        self.keys = {}
        lines = []
        for line in (self.env.parent / ".env.example").read_text().splitlines():
            if line.endswith("=CHANGE_ME"):
                key = line.split("=")[0]
                self.keys[key] = secrets.token_hex(32)
                line = f"{key}={self.keys[key]}"
            lines.append(line)
        self.env.write_text("\n".join(lines) + "\n")
        self.env.chmod(0o600)
        shutil.copy(self.env, self.original)
        for name in ("docker", "flutter"):
            target = self.root / name
            shutil.copy(ROOT / f"scripts/tests/{name}.sh", target)
            target.chmod(0o700)
        for file in ("backend/Dockerfile", "backend/.dockerignore", "backend/package.json",
                     "backend/prisma.config.ts", "backend/prisma/schema.prisma",
                     "backend/tsconfig.json", "backend/nest-cli.json", "backend/src/main.ts",
                     "frontend/lib/main.dart", "frontend/assets/a b", "frontend/web/index.html",
                     "frontend/pubspec.lock", "frontend/pubspec.yaml"):
            target = self.root / file
            target.parent.mkdir(exist_ok=True, parents=True)
            target.write_text("fixture")
        self.command("git init -q")

    def command(self, command, code=0, **overrides):
        env = dict(PATH=f"{self.root}:/usr/bin:/bin", HOME=str(self.root),
                   DOCKER_HOST="unix:///nonexistent-moment-test.sock",
                   SENTINEL=self.keys["POSTGRES_PASSWORD"])
        env.update(overrides)
        result = subprocess.run(["bash", "-c", command], cwd=self.root, env=env,
                                text=True, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, timeout=30)
        if any(value in result.stdout for value in self.keys.values()):
            self.fail("A fixture secret escaped into output.")
        self.assertEqual(result.returncode, code, result.stdout)
        if code == 2:
            self.assertIn("BLOCKED", result.stdout)
        return result.stdout

    def change(self, key):
        self.env.write_text(self.original.read_text().replace(self.keys[key], "x" * 64))

    def test_clean_install_and_second_up(self):
        self.env.unlink()
        self.active.unlink()
        self.command(UP)
        self.assertEqual(self.env.stat().st_mode & 0o777, 0o600)
        self.assertEqual(self.record.stat().st_mode & 0o777, 0o600)
        self.assertRegex(self.record.read_text(), r"^[a-f0-9]{64}\n$")
        self.command(UP)
        self.assertEqual(self.builds(), 1)

    def test_correct_and_stopped(self):
        self.command(CHECK)
        self.assertFalse(self.record.exists())
        self.command(CHECK, STATE="exited")
        self.change("MOMENT_DB_PASSWORD")
        self.command(CHECK, 2, STATE="exited")

    def test_all_secrets_without_metadata(self):
        for key in self.keys:
            self.change(key)
            self.command(CHECK + " record", 2)
            self.assertFalse(self.record.exists())

    def test_legacy_stopped_container_with_changed_database(self):
        self.env.write_text(self.env.read_text().replace("POSTGRES_DB=moment", "POSTGRES_DB=restored"))
        self.command(UP, 2, STATE="exited")
        self.assertFalse(self.record.exists())

    def test_removed_containers(self):
        self.command(UP, 2, MISSING="all")
        self.command(CHECK + " record")
        digest = self.record.read_bytes()
        self.command(CHECK + " up", MISSING="all")
        for key in self.keys:
            self.change(key)
            self.command(UP, 2, MISSING="all")
            self.assertEqual(self.record.read_bytes(), digest)
        self.assertFalse((self.root / "actions").exists())

    def test_missing_env(self):
        self.env.unlink()
        self.command(UP, 2, MISSING="all")
        self.assertFalse(self.env.exists())

    def test_engine_restore_and_partial_volume(self):
        self.command(CHECK + " record")
        digest = self.record.read_bytes()
        for override in (dict(ENGINE="other"), dict(CREATED="restored"),
                         dict(ABSENT="postgres_data"), dict(OWNER="other"),
                         dict(MOUNT="another_volume")):
            self.command(UP, 2, **override)
            self.assertEqual(self.record.read_bytes(), digest)
        self.active.unlink()
        self.command(UP, 2)

    def test_metadata_permissions_corruption_and_symlink(self):
        self.command(CHECK + " record")
        self.record.chmod(0o644)
        self.command(UP, 2)
        self.record.chmod(0o600)
        self.record.write_text("invalid")
        self.command(UP, 2)
        self.assertEqual(self.record.read_text(), "invalid")
        self.record.unlink()
        self.record.symlink_to(self.original)
        self.command(UP, 2)

    def test_docker_errors(self):
        for failure in ("volume ls", "volume inspect", "network ls", "ps -a",
                        "exec postgres", "exec n8n", "cp n8n:/run/secrets/n8n_key"):
            self.command(CHECK + " record", 2, FAIL=failure)
            self.assertFalse(self.record.exists())
        self.env.unlink()
        self.active.unlink()
        self.command(UP, 2, FAIL="volume ls")
        self.assertFalse(self.env.exists())

    def test_env_precedence_ports_and_concurrent_edit(self):
        self.command(CHECK + " record", POSTGRES_PASSWORD="override", CADDY_PORT="3333",
                     N8N_ENCRYPTION_KEY="override", COMPOSE_REMOVE_ORPHANS="1")
        self.env.write_text(self.env.read_text().replace("CADDY_PORT=8080", "CADDY_PORT=8181"))
        self.command(CHECK)
        self.command("source scripts/infra-common.sh; infra_init; echo >> infra/docker/.env; infra_compose config", 2)

    def test_lock_and_logs(self):
        fd = os.open(self.env.parent, os.O_RDONLY)
        self.addCleanup(os.close, fd)
        fcntl.flock(fd, fcntl.LOCK_EX)
        self.command(UP, 2)
        fcntl.flock(fd, fcntl.LOCK_UN)
        log = self.command("./scripts/infra-logs.sh")
        self.assertIn("service ready", log)
        self.assertNotIn("Authorization", log)

    def test_logs_after_local_password_edit(self):
        self.change("POSTGRES_PASSWORD")
        self.command("./scripts/infra-logs.sh")

    def test_backend_cli_failure_never_triggers_rebuild(self):
        self.command(UP, 2, FAIL="image ls")
        self.assertFalse((self.root / "actions").exists())

    def test_backend_prisma_inputs(self):
        def fingerprint():
            self.command(UP)
            return (self.root / "builds-backend").read_text().splitlines()[-1]

        before = fingerprint()
        generated = self.root / "backend/src/generated/prisma/client.ts"
        generated.parent.mkdir(parents=True)
        generated.write_text("ignored")
        self.assertEqual(before, fingerprint())
        for name in ("prisma/schema.prisma", "prisma.config.ts"):
            (self.root / "backend" / name).write_text("changed")
            after = fingerprint()
            self.assertNotEqual(before, after)
            before = after

    def test_runtime_launcher_only_exports_application_credentials(self):
        node = self.root / "node"
        node.write_text("""#!/usr/bin/env bash
set -euo pipefail
[[ "$MOMENT_DB_USER" == moment_app && "$MOMENT_DB_NAME" == moment ]]
[[ "$MOMENT_DB_HOST" == 127.0.0.1 && "$MOMENT_DB_PORT" == 5432 ]]
[[ -n "$MOMENT_DB_PASSWORD" && ! -v POSTGRES_PASSWORD && ! -v MOMENT_MIGRATION_PASSWORD ]]
[[ ! -v N8N_ENCRYPTION_KEY && ! -v MIGRATION_DATABASE_URL && ! -v SHADOW_DATABASE_URL ]]
flock -n ../infra/docker true
""")
        node.chmod(0o700)
        launch = "bash scripts/with-runtime-db.sh check"
        self.command(launch, 2)
        self.command(CHECK + " record")
        self.command(launch, FAIL="exec postgres", POSTGRES_PASSWORD="override",
                     MOMENT_MIGRATION_PASSWORD="override", N8N_ENCRYPTION_KEY="override",
                     SHADOW_DATABASE_URL="override", MIGRATION_DATABASE_URL="override")
        self.change("MOMENT_DB_PASSWORD")
        self.command(launch, 2)

    def test_missing_env_after_volume_loss(self):
        self.command(CHECK + " record")
        self.active.unlink()
        self.env.unlink()
        self.command(UP, 2)
        self.assertFalse(self.env.exists())

    def test_stale_mount_only_recreates_caddy(self):
        (self.root / "stale").touch()
        self.command(UP)
        actions = (self.root / "actions").read_text().splitlines()
        self.assertEqual(len(actions), 2)
        self.assertEqual(actions[0], "up -d --no-deps --force-recreate --no-build caddy")
        self.assertNotIn("--force-recreate", actions[1])

    def builds(self):
        return len((self.front / "builds").read_text().splitlines())

    def test_sources_assets_and_filenames(self):
        self.command(WEB)
        inode = self.web.stat().st_ino
        main = self.front / "lib/main.dart"
        extra = self.front / "lib/extra.dart"
        renamed = self.front / "lib/renamed.dart"
        asset = self.front / "assets/new asset"
        changes = [lambda: main.write_text("changed"), lambda: extra.touch(),
                   lambda: extra.rename(renamed), renamed.unlink,
                   lambda: asset.write_text("asset"), asset.unlink]
        for expected, change in enumerate(changes, 2):
            change()
            os.utime(main, (1, 1))
            self.command(WEB)
            self.assertEqual(self.builds(), expected)
            self.assertEqual(self.web.stat().st_ino, inode)
        self.assertFalse((self.web / "assets/new asset").exists())
        self.assertEqual((self.web / "main.dart.js").read_text(), "changed")

    def test_unchanged_inputs_and_ignored_caches(self):
        self.command(WEB)
        (self.front / "lib/main.dart").touch()
        for path in ("build", ".dart_tool", ".cache", "assets/.cache"):
            target = self.front / path
            target.mkdir(exist_ok=True)
            (target / "noise").touch()
        self.command(WEB)
        self.assertEqual(self.builds(), 1)

    def test_locale_inputs(self):
        self.command(WEB)
        generated = self.front / "lib/l10n/generated"
        generated.mkdir(parents=True)
        (generated / "strings.dart").write_text("derived")
        self.command(WEB)
        self.assertEqual(self.builds(), 1)
        (generated.parent / "app_vi.arb").write_text("changed")
        self.command(WEB)
        self.assertEqual(self.builds(), 2)

    def test_sdk_pubspec_web_and_artifacts(self):
        self.command(WEB)
        for name in ("pubspec.yaml", "pubspec.lock", "web/index.html"):
            (self.front / name).write_text("changed")
            self.command(WEB)
        self.command(WEB, SDK="2")
        (self.web / "assets/a b").unlink()
        self.command(WEB, SDK="2")
        (self.web / "main.dart.js").write_text("broken")
        self.command(WEB, SDK="2")
        self.assertEqual(self.builds(), 7)

    def test_failed_build_preserves_previous_release(self):
        self.command(WEB)
        stamp = self.stamp.read_bytes()
        index = (self.web / "index.html").read_bytes()
        (self.front / "lib/main.dart").write_text("broken")
        for failure, status in (("flutter", 1), ("incomplete", 2), ("change", 2)):
            self.command(WEB, status, FAIL=failure)
            self.assertEqual(self.stamp.read_bytes(), stamp)
            self.assertEqual((self.web / "index.html").read_bytes(), index)
            self.assertFalse(list(self.web.parent.glob(".moment-*/*")))


if __name__ == "__main__":
    unittest.main(verbosity=2)
