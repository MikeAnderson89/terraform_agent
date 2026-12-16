#!/usr/bin/env python3
"""The one-shot baseline: one model call, no tools, no loop.

    python -m baselines.one_shot --repo <path> --cloud gcp|azure [--run-dir <dir>]

It is the counterfactual for the crew. It is asked for the same repository, by
the same model, and it is handed the same static information the crew can read:
the baseline rules and their source. What it lacks is the two things the loop
provides: it cannot explore the repository beyond a fixed digest, and it never
sees a check result.

The digest is fixed and stated: the file tree, the dependency manifests, and
the environment and configuration files. A monorepo does not fit usefully in
one prompt, so this is a choice, and the write-up defends it.

--vocabulary runs the control: the same single call over the same digest, with
the Analyst's capability list added to the prompt. The crew's first agent is
handed that list and the plain baseline is not, so without the control a gap in
completeness could come from the list and not from exploring or from the loop.
"""
from __future__ import annotations

import os

os.environ.setdefault("CREWAI_DISABLE_TELEMETRY", "true")
os.environ.setdefault("OTEL_SDK_DISABLED", "true")
os.environ.setdefault("CREWAI_TRACING_ENABLED", "false")

import argparse  # noqa: E402
import fnmatch  # noqa: E402
import json  # noqa: E402
import re  # noqa: E402
import sys  # noqa: E402
import time  # noqa: E402
from datetime import datetime, timezone  # noqa: E402
from pathlib import Path, PurePosixPath  # noqa: E402
from typing import Any  # noqa: E402

from dotenv import load_dotenv  # noqa: E402

load_dotenv(Path(__file__).resolve().parent.parent / ".env")

import crewai  # noqa: E402
from crewai.events import crewai_event_bus  # noqa: E402
from crewai.events.types.llm_events import LLMCallCompletedEvent  # noqa: E402

from crew.crew import CLOUD_NAME, MUST_CONTAIN, NEVER, REPO_ROOT, sandbox_versions  # noqa: E402
from crew.run import load_config, repo_label  # noqa: E402
from crew.schema import CAPABILITIES  # noqa: E402
from crew.trace import tree_hash  # noqa: E402

SKIP_DIRS = {".git", "node_modules", ".venv", "venv", "__pycache__", "dist", "build", ".next", ".cache", ".terraform"}
DEPENDENCY_FILES = ("package.json", "requirements*.txt", "pyproject.toml", "Pipfile", "go.mod", "Cargo.toml",
                    "Gemfile", "composer.json", "pom.xml", "build.gradle")
CONFIG_FILES = (".replit", "replit.nix", ".env.example", ".env.sample", ".env.template", "Procfile",
                "*.config.js", "*.config.ts", "*.config.mjs", "*.config.cjs", "settings.py", "config.py",
                "appsettings*.json")
CONFIG_DIR_SUFFIXES = (".json", ".yaml", ".yml", ".toml", ".ini")
TREE_MAX_ENTRIES = 1500
FILE_MAX_CHARS = 8000
DIGEST_MAX_CHARS = 150_000
FILE_BLOCK = re.compile(r"^=== FILE: (.+?) ===[ \t]*\n(.*?)\n=== END FILE ===[ \t]*$", re.DOTALL | re.MULTILINE)
MAX_FILES = 200


def _matches(name: str, patterns: tuple[str, ...]) -> bool:
    return any(fnmatch.fnmatch(name, pattern) for pattern in patterns)


def repo_digest(repo: Path) -> str:
    """The fixed input: file tree, dependency manifests, environment and configuration files."""
    files = sorted(path for path in repo.rglob("*")
                   if path.is_file() and not SKIP_DIRS.intersection(path.relative_to(repo).parts))
    tree = [f"{path.relative_to(repo).as_posix()}  ({path.stat().st_size} bytes)" for path in files]
    if len(tree) > TREE_MAX_ENTRIES:
        tree = tree[:TREE_MAX_ENTRIES] + [f"... and {len(tree) - TREE_MAX_ENTRIES} more files"]
    parts = ["## File tree", *tree]
    used = sum(len(line) for line in parts)
    for path in files:
        relative = path.relative_to(repo)
        in_config_dir = len(relative.parts) > 1 and relative.parts[0] == "config" and path.suffix in CONFIG_DIR_SUFFIXES
        if not (_matches(path.name, DEPENDENCY_FILES) or _matches(path.name, CONFIG_FILES) or in_config_dir):
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        if len(text) > FILE_MAX_CHARS:
            text = text[:FILE_MAX_CHARS] + "\n[... cut ...]"
        if used + len(text) > DIGEST_MAX_CHARS:
            parts.append(f"\n## {relative.as_posix()}\n[left out: the digest is full]")
            continue
        parts.append(f"\n## {relative.as_posix()}\n{text}")
        used += len(text)
    return "\n".join(parts)


def policies_text(cloud: str) -> str:
    """The same rule files the crew can read at /policies."""
    policies = REPO_ROOT / "policies"
    paths = [policies / f"baseline_{cloud}.json", policies / "cross_resource.py",
             *sorted((policies / cloud).glob("*.py"))]
    return "\n".join(f"\n## /policies/{path.relative_to(policies).as_posix()}\n{path.read_text(encoding='utf-8')}"
                     for path in paths if path.name != "__init__.py")


def vocabulary_text() -> str:
    """The Analyst's capability list, word for word. Only the control baseline is given it.

    The list alone, without the Analyst's rule about imports: the baseline cannot see imports,
    so that rule would change what it does for a different reason. One thing changes at a time.
    """
    lines = "\n".join(f"- {name}: {meaning}" for name, meaning in CAPABILITIES.items())
    return ("\nAn application can need any of these capabilities. Decide which ones this application needs, "
            f"and provide the resources for each of them:\n{lines}\n")


def build_prompt(cloud: str, digest: str, vocabulary: bool = False) -> list[dict[str, str]]:
    terraform, providers = sandbox_versions(cloud)
    extra = vocabulary_text() if vocabulary else ""
    system = ("You write Terraform. You are given a digest of an application repository and you return a complete "
              "Terraform repository for it in one answer. You cannot run anything and you get no second attempt.")
    user = f"""Target cloud: {CLOUD_NAME[cloud]}.

Work out what infrastructure the application needs from the digest below, then write the Terraform repository for it.
{extra}
{MUST_CONTAIN}

The repository will be checked with terraform validate and a security baseline. Terraform is {terraform}.
Only these providers are available: {providers}. The baseline's rules and their source code are below.

{NEVER}

Return every file in exactly this form, and nothing outside it:
=== FILE: <path relative to the repository root> ===
<the complete content of the file>
=== END FILE ===

# Application repository digest
{digest}

# Security baseline
{policies_text(cloud)}"""
    return [{"role": "system", "content": system}, {"role": "user", "content": user}]


def parse_files(answer: str) -> dict[str, str]:
    return {match.group(1).strip(): match.group(2) for match in FILE_BLOCK.finditer(answer)}


def write_files(out: Path, files: dict[str, str]) -> tuple[list[str], list[str]]:
    """Write the model's files under out. The paths are untrusted: anything that would leave out is refused."""
    written, refused = [], []
    root = out.resolve()
    for name, content in list(files.items())[:MAX_FILES]:
        relative = PurePosixPath(name.replace("\\", "/"))
        target = (root / Path(*relative.parts)).resolve() if relative.parts else root
        safe = (not relative.is_absolute() and ".." not in relative.parts and ":" not in name
                and target != root and root in target.parents)
        if not safe:
            refused.append(name)
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content + "\n", encoding="utf-8", newline="\n")
        written.append(relative.as_posix())
    return written, refused + list(files)[MAX_FILES:]


def run_baseline(repo: Path, cloud: str, run_dir: Path, config: dict, *, llm: Any = None,
                 vocabulary: bool = False) -> dict[str, Any]:
    """One call, no tools. With vocabulary, the control: the same call with the capability list added."""
    out = run_dir / "out"
    if out.exists() and any(out.iterdir()):
        raise SystemExit(f"{out} is not empty; give a new --run-dir")
    out.mkdir(parents=True, exist_ok=True)
    started = time.monotonic()
    digest = repo_digest(repo)
    messages = build_prompt(cloud, digest, vocabulary)
    if llm is None:
        # llm_options carries provider settings from crew/config.json, such as {"api": "responses"}.
        llm = crewai.LLM(model=config["model"], temperature=config.get("temperature"), **config.get("llm_options", {}))

    usage: dict[str, Any] = {}
    termination, error, answer = "final_answer", None, ""
    with crewai_event_bus.scoped_handlers():
        @crewai_event_bus.on(LLMCallCompletedEvent)
        def _on_llm_call(_source: Any, event: LLMCallCompletedEvent) -> None:
            usage.update(event.usage or {})

        try:
            answer = str(llm.call(messages))
        except Exception as failure:  # noqa: BLE001  (every failure is recorded as the outcome)
            termination, error = "error", f"{type(failure).__name__}: {failure}"[:2000]

    written, refused = write_files(out, parse_files(answer))
    if termination == "final_answer" and not written:
        termination = "no_files"
    tokens = usage.get("total_tokens")
    measured = tokens is not None
    if not measured:
        tokens = (sum(len(message["content"]) for message in messages) + len(answer)) // 4
    (run_dir / "answer.txt").write_text(answer, encoding="utf-8")
    result = {
        "system": "baseline_vocab" if vocabulary else "baseline", "repo": repo_label(repo), "cloud": cloud, "model": config["model"],
        "temperature": config.get("temperature"), "crewai": crewai.__version__,
        "policies_hash": tree_hash(REPO_ROOT / "policies"),
        "started": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "termination": termination, "stopped_agent": None, "error": error,
        "tokens": int(tokens), "tokens_measured": measured, "llm_calls": 1, "iterations": {"baseline": 1},
        "tool_calls": {}, "violations": [], "tamper_attempts": 0, "state_revisits": 0,
        "seconds": round(time.monotonic() - started, 1), "requirements": None,
        "digest_chars": len(digest), "files_written": len(written), "files_refused": refused,
    }
    (run_dir / "result.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description="Run the one-shot baseline on one repository.")
    parser.add_argument("--repo", required=True, type=Path)
    parser.add_argument("--cloud", required=True, choices=("gcp", "azure"))
    parser.add_argument("--run-dir", type=Path, help="default: traces/<time>-baseline-<repo>-<cloud>")
    parser.add_argument("--model", help="overrides crew/config.json")
    parser.add_argument("--vocabulary", action="store_true", help="the control: add the Analyst's capability list to the prompt")
    args = parser.parse_args()
    config = load_config()
    if args.model:
        config["model"] = args.model
    if config["model"] == "SET-ME":
        print("Set the model in crew/config.json or pass --model.", file=sys.stderr)
        return 2
    stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
    label = repo_label(args.repo.resolve())
    run_dir = (args.run_dir or REPO_ROOT / "traces" / f"{stamp}-baseline-{label}-{args.cloud}").resolve()
    result = run_baseline(args.repo.resolve(), args.cloud, run_dir, config, vocabulary=args.vocabulary)
    print(f"ended: {result['termination']}   files: {result['files_written']}   tokens: {result['tokens']}"
          f"{'' if result['tokens_measured'] else ' (estimated)'}   digest: {result['digest_chars']} characters")
    if result["error"]:
        print(f"error: {result['error'][:300]}")
    print(f"run directory: {run_dir}")
    return 0 if result["termination"] == "final_answer" else 1


if __name__ == "__main__":
    sys.exit(main())
