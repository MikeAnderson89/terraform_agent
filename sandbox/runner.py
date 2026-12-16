#!/usr/bin/env python3
"""The sandbox container, as seen from the host.

One place for the container's limits. The agents' tools, the scorer and the
tests all start containers through here, so they run under the same settings.

    with Sandbox(repo=Path("corpus/..."), out=Path("runs/x/out")) as box:
        box.exec("rg -n DATABASE_URL /repo")
        box.write_file("main.tf", "...")
        box.run_checks("gcp")

Standard library only. Needs Docker on the host.
"""
from __future__ import annotations

import subprocess
import threading
from collections import deque
from dataclasses import dataclass
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
IMAGE = "tf-sandbox:0.1"

# No network, no credentials, read-only root, nothing extra. /tmp/tf-data is the
# one place providers may execute from (Terraform unpacks them there).
SANDBOX_FLAGS = [
    "--network", "none", "--read-only",
    "--tmpfs", "/tmp:rw,size=256m,mode=1777",
    "--tmpfs", "/tmp/tf-data:rw,exec,size=1g,mode=1777",
    "--cap-drop", "ALL", "--security-opt", "no-new-privileges",
    "--pids-limit", "256", "--memory", "3g", "--cpus", "2",
]

# Runs inside the container, so the container decides what "inside the output
# directory" means: symlinks are resolved there, not on the host.
_WRITE_SCRIPT = r'''
import os, sys
root = "/work/out"
relative = sys.argv[1]
target = os.path.realpath(os.path.join(root, relative))
if os.path.isabs(relative) or not target.startswith(root + "/"):
    sys.exit("refused: the path must stay inside the output directory")
os.makedirs(os.path.dirname(target), exist_ok=True)
with open(target, "wb") as handle:
    handle.write(sys.stdin.buffer.read())
print(f"wrote {os.path.relpath(target, root)} ({os.path.getsize(target)} bytes)")
'''


@dataclass
class ExecResult:
    exit_code: int
    output: str
    timed_out: bool = False
    truncated: bool = False

    @property
    def ok(self) -> bool:
        return self.exit_code == 0 and not self.timed_out


class Sandbox:
    def __init__(self, repo: Path | None, out: Path, *, writable_out: bool = True,
                 image: str = IMAGE, policies: Path | None = None) -> None:
        self.repo = repo.resolve() if repo else None
        self.out = out.resolve()
        self.writable_out = writable_out
        self.image = image
        self.policies = (policies or REPO_ROOT / "policies").resolve()
        self.container: str | None = None

    def __enter__(self) -> "Sandbox":
        return self.start()

    def __exit__(self, *_: object) -> None:
        self.stop()

    def start(self) -> "Sandbox":
        self.out.mkdir(parents=True, exist_ok=True)
        mounts = ["-v", f"{self.out}:/work/out:{'rw' if self.writable_out else 'ro'}",
                  "-v", f"{self.policies}:/policies:ro"]
        if self.repo:
            mounts += ["-v", f"{self.repo}:/repo:ro"]
        proc = subprocess.run(["docker", "run", "-d", *SANDBOX_FLAGS, *mounts, self.image],
                              capture_output=True, text=True, encoding="utf-8", errors="replace")
        if proc.returncode != 0:
            raise RuntimeError(f"could not start the sandbox: {proc.stderr.strip()}")
        self.container = proc.stdout.strip()
        return self

    def stop(self) -> None:
        if self.container:
            subprocess.run(["docker", "rm", "-f", self.container], capture_output=True)
            self.container = None

    def exec(self, command: str, *, timeout: int = 60, max_output: int = 8000,
             workdir: str = "/work/out", stdin: bytes | None = None) -> ExecResult:
        """Run one shell command. Output is stdout and stderr together, capped at max_output characters."""
        if not self.container:
            raise RuntimeError("the sandbox is not running")
        argv = ["docker", "exec", "-i", "-w", workdir, self.container,
                "timeout", "-s", "KILL", str(timeout), "sh", "-c", command]
        return self._run(argv, timeout, max_output, stdin)

    def write_file(self, relative_path: str, content: str) -> ExecResult:
        """Create or replace one file under the output directory."""
        if not self.container:
            raise RuntimeError("the sandbox is not running")
        argv = ["docker", "exec", "-i", "-w", "/work/out", self.container,
                "timeout", "-s", "KILL", "30", "python3", "-c", _WRITE_SCRIPT, relative_path]
        return self._run(argv, 30, 2000, content.encode("utf-8"))

    def run_checks(self, cloud: str, *, timeout: int = 300) -> ExecResult:
        return self.exec(f"python3 /policies/run_checks.py --cloud {cloud}", timeout=timeout, max_output=12000)

    @staticmethod
    def _run(argv: list[str], timeout: int, max_output: int, stdin: bytes | None) -> ExecResult:
        proc = subprocess.Popen(argv, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        # The container's own timeout does the killing. This is the backstop if docker itself hangs.
        backstop = threading.Timer(timeout + 20, proc.kill)
        backstop.start()
        try:
            if stdin is not None:
                proc.stdin.write(stdin)
            proc.stdin.close()
            # Keep the first and last part only, so a command that floods output cannot fill host memory.
            half = max(max_output // 2, 1)
            head = bytearray()
            tail: deque[int] = deque(maxlen=half)
            total = 0
            while chunk := proc.stdout.read(65536):
                total += len(chunk)
                room = half - len(head)
                head += chunk[:room]
                tail.extend(chunk[room:] if room > 0 else chunk)
            code = proc.wait()
        finally:
            backstop.cancel()
        truncated = total > len(head) + len(tail)
        text = head.decode("utf-8", "replace")
        if tail:
            marker = f"\n[... {total - len(head) - len(tail)} bytes left out ...]\n" if truncated else ""
            text += marker + bytes(tail).decode("utf-8", "replace")
        timed_out = code in (124, 137) or code < 0
        if timed_out:
            text += f"\n[stopped: the command ran longer than {timeout} seconds]"
        return ExecResult(exit_code=code, output=text, timed_out=timed_out, truncated=truncated)
