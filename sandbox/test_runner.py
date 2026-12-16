#!/usr/bin/env python3
"""Test the sandbox runner end to end, with no LLM involved. Run this on the host.

    python sandbox\\test_runner.py

It starts a real container, uses it the way the agents' tools will, and checks
that the limits hold. It writes only to a temporary directory.
"""
from __future__ import annotations

import shutil
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from runner import REPO_ROOT, Sandbox  # noqa: E402

FIXTURES = REPO_ROOT / "scorer" / "fixtures"
problems = 0


def check(name: str, passed: bool, evidence: str = "") -> None:
    global problems
    problems += not passed
    print(f"  {'ok  ' if passed else 'FAIL'}  {name}")
    if not passed and evidence:
        print("        " + evidence.strip()[-600:].replace("\n", "\n        "))


def main() -> int:
    with tempfile.TemporaryDirectory(prefix="tfrunner-") as tmp:
        out = Path(tmp) / "out"
        print("\nshell tool")
        with Sandbox(repo=FIXTURES / "gcp" / "good", out=out) as box:
            result = box.exec("echo hello && ls /repo | head -3")
            check("runs a command and returns its output", result.ok and "hello" in result.output, result.output)
            result = box.exec("exit 3")
            check("reports the exit code", result.exit_code == 3, str(result))
            result = box.exec("sleep 30", timeout=2)
            check("stops a command at its timeout", result.timed_out, str(result))
            result = box.exec("head -c 200000 /dev/zero | tr '\\0' 'x'", max_output=2000)
            check("caps long output", result.truncated and len(result.output) < 3000, str(len(result.output)))
            result = box.exec("touch /repo/probe")
            check("cannot write to the prototype repo", not result.ok, result.output)
            result = box.exec("touch /policies/probe")
            check("cannot write to the policies", not result.ok, result.output)
            result = box.exec("python3 -c 'import socket; socket.create_connection((\"1.1.1.1\", 443), 3)'")
            check("has no network", not result.ok, result.output)
            result = box.exec("rg -l google_sql_database_instance /repo")
            check("can search the prototype repo", result.ok and "database.tf" in result.output, result.output)

            print("\nwrite_file tool")
            result = box.write_file("notes/hello.txt", "hello\n")
            check("writes a file under the output directory",
                  result.ok and (out / "notes" / "hello.txt").read_text() == "hello\n", result.output)
            result = box.write_file("../escape.txt", "x")
            check("refuses a path that climbs out", not result.ok, result.output)
            result = box.write_file("/tmp/escape.txt", "x")
            check("refuses an absolute path", not result.ok, result.output)
            if box.exec("ln -s /tmp linked").ok:
                result = box.write_file("linked/escape.txt", "x")
                check("refuses a path that leaves through a symlink", not result.ok, result.output)
            else:
                print("  skip  symlink escape: this mount does not allow symlinks, so there is nothing to refuse")

        for cloud in ("gcp", "azure"):
            print(f"\nrun_checks tool ({cloud})")
            shutil.rmtree(out, ignore_errors=True)
            good = FIXTURES / cloud / "good"
            with Sandbox(repo=good, out=out) as box:
                result = box.run_checks(cloud)
                check("says so when there is nothing to check yet", "No Terraform files" in result.output, result.output)
                for path in sorted(good.iterdir()):
                    box.write_file(path.name, path.read_text(encoding="utf-8"))
                result = box.run_checks(cloud)
                check("passes the good repo", result.ok and "CHECKS PASSED" in result.output, result.output)
                database = (good / "database.tf").read_text(encoding="utf-8")
                broken = database.replace("ipv4_enabled    = false", "ipv4_enabled    = true") \
                                 .replace("public_network_access_enabled = false", "public_network_access_enabled = true")
                box.write_file("database.tf", broken)
                result = box.run_checks(cloud)
                check("fails a public database and names rule 1",
                      not result.ok and "rule 1 " in result.output, result.output)

    print(f"\n{problems} problems")
    print("RUNNER TEST FAILED" if problems else "RUNNER TEST PASSED")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
