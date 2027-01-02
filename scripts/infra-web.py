"""Build Flutter Web ngoài thư mục Caddy đang đọc. Bên gọi giữ infra_lock."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

FRONTEND = Path(__file__).resolve().parents[1] / "frontend"
BUILD = FRONTEND / "build"
WEB = BUILD / "web"
STAMP = BUILD / ".moment-web.sha256"
REQUIRED = ("index.html", "main.dart.js", "flutter_bootstrap.js")
EXCLUDED = {"build", ".dart_tool", ".pub-cache", ".cache", "__pycache__", "node_modules"}
FLAGS = ("build", "web", "--no-pub", "--release", "--no-web-resources-cdn")


def blocked(message):
    print(f"BLOCKED — {message}", file=sys.stderr)
    raise SystemExit(2)


def files(root, exclude=()):
    # Không bỏ qua lỗi đọc thư mục hoặc đi theo symlink ngoài cây dự án.
    if root.is_symlink():
        blocked("Kiểm tra symlink trong đầu vào hoặc bản build Web.")
    if not root.exists():
        return
    if root.is_file():
        yield root
        return
    for child in sorted(root.iterdir()):
        # gen-l10n rebuilds these files from the tracked ARB sources during pub get.
        if child == FRONTEND / "lib/l10n/generated" and not child.is_symlink():
            continue
        if child.name not in exclude:
            yield from files(child, exclude)


def add_files(digest, root, paths):
    for path in paths:
        digest.update(os.fsencode(path.relative_to(root)) + b"\0")
        with path.open("rb") as stream:
            digest.update(hashlib.file_digest(stream, "sha256").digest())


def inputs():
    sdk = json.loads(subprocess.check_output(["flutter", "--version", "--machine"]))
    versions = {k: sdk[k] for k in (
        "frameworkVersion", "frameworkRevision", "engineRevision", "dartSdkVersion"
    )}
    versions["engineContentHash"] = sdk.get("engineContentHash")
    digest = hashlib.sha256(json.dumps([FLAGS, versions], sort_keys=True).encode())
    for name in ("lib", "assets", "web", "pubspec.yaml", "pubspec.lock",
                 "pubspec_overrides.yaml", "l10n.yaml", "build.yaml"):
        add_files(digest, FRONTEND, files(FRONTEND / name, EXCLUDED))
    return digest.hexdigest()


def artifacts(directory):
    if not all((directory / name).is_file() and (directory / name).stat().st_size
               for name in REQUIRED):
        return None
    digest = hashlib.sha256()
    add_files(digest, directory, files(directory))
    return digest.hexdigest()


def build(force):
    os.chdir(FRONTEND)
    if not shutil.which("flutter"):
        os.environ["PATH"] += os.pathsep + str(Path.home() / "development/flutter/bin")
    if not shutil.which("flutter") or not shutil.which("rsync"):
        blocked("Cần Flutter và rsync để kiểm tra và build Web.")
    if any(p.is_symlink() for p in (BUILD, WEB, STAMP)):
        blocked("Đường dẫn build Web không được là symlink.")
    before = inputs()
    if not force and STAMP.is_file():
        current = artifacts(WEB)
        if current and STAMP.read_bytes() == f"{before} {current}\n".encode():
            print("Flutter Web đã khớp đầu vào và artifact.")
            return

    BUILD.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=BUILD, prefix=".moment-") as scratch:
        stage = Path(scratch) / "web"
        subprocess.run(["flutter", "pub", "get", "--enforce-lockfile"], check=True)
        subprocess.run(["flutter", *FLAGS, f"--output={stage}"], check=True)
        output = artifacts(stage)
        if not output or inputs() != before:
            blocked("Artifact thiếu hoặc đầu vào đã đổi khi build. Giữ bản Web cũ.")
        # Giữ inode của bind mount. rsync thay từng file sau khi chép xong.
        WEB.mkdir(exist_ok=True)
        subprocess.run(["rsync", "-rc", "--delay-updates", "--delete-delay",
                        f"{stage}/", f"{WEB}/"], check=True)
        if artifacts(WEB) != output:
            blocked("Nội dung Web sau đồng bộ không khớp. Chạy lại infra-up.sh.")
        stamp = Path(scratch) / "stamp"
        stamp.write_text(f"{before} {output}\n")
        stamp.replace(STAMP)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--force", action="store_true")
    try:
        build(parser.parse_args().force)
    except (OSError, subprocess.CalledProcessError, ValueError, KeyError) as error:
        raise SystemExit(f"FAILED — Flutter Web ({type(error).__name__}). Chưa cập nhật fingerprint.") from None
