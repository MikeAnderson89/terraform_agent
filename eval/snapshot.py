#!/usr/bin/env python3
"""Make the input snapshot of a real repository: the copy the agents are allowed to see.

    python -m eval.snapshot --source <path to the real repo> --id A1 [--exclude GLOB ...] [--keep GLOB ...]

The real repositories contain the answer. Their Terraform is the ground truth,
their pipelines name the resources, their documentation may describe the
infrastructure, and their .env files hold secrets. None of that may reach the
agents, so the crew never mounts a real repository directly. It mounts this
snapshot: application code and configuration only.

The snapshot is written to corpus/real/<ID>/repo (gitignored). The report lists
what was left out and why, then lists kept files that mention infrastructure,
for a person to review. The report is advisory: you decide what else to exclude.
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import shutil
import sys
from collections import Counter
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
MAX_FILE_BYTES = 2_000_000

# (reason, directory names, file globs). Matching is case-insensitive.
RULES = [
    ("version control, dependencies and build output",
     {".git", "node_modules", ".venv", "venv", "__pycache__", "dist", "build", ".next", ".cache", "coverage",
      ".pytest_cache", ".mypy_cache", ".ruff_cache", ".turbo"},
     ["*.pyc", "*.log", "package-lock.json", "pnpm-lock.yaml", "yarn.lock", "poetry.lock", "uv.lock"]),
    ("infrastructure as code: this is the ground truth",
     {"terraform", "infra", "infrastructure", "iac", "bicep", "pulumi", "k8s", "kubernetes", "helm", ".terraform"},
     ["*.tf", "*.tfvars", "*.tfstate", "*.tfstate.*", "*.tf.json", ".terraform.lock.hcl", "*.bicep", "*.bicepparam"]),
    ("deployment pipelines and container build files: written to take the prototype to production",
     {".github", ".gitlab", ".azuredevops", ".circleci", "deploy", "deployment", "deployments", "pipelines", "scripts-deploy"},
     ["Dockerfile", "Dockerfile.*", "*.dockerfile", ".dockerignore", "docker-compose*.yml", "docker-compose*.yaml",
      "cloudbuild*.yaml", "cloudbuild*.yml", "azure-pipelines*.yml", "azure-pipelines*.yaml", ".gitlab-ci.yml",
      "skaffold.yaml", "app.yaml", "service.yaml"]),
    ("secrets",
     set(),
     [".env", ".env.*", "*.pem", "*.key", "*.pfx", "*.p12", "credentials*.json", "*service-account*.json", "*serviceaccount*.json"]),
    ("documentation: prose may describe the infrastructure the app received",
     {"docs", "doc", "documentation", "adr", "runbooks"},
     ["*.md", "*.mdx", "*.rst", "*.adoc", "*.docx", "*.pdf", "*.pptx"]),
]
NEVER_EXCLUDED = [".env.example", ".env.sample", ".env.template"]

# Words that suggest a kept file describes deployed infrastructure rather than using a service.
LEAK_TERMS = re.compile(
    r"terraform|tfstate|gcloud |az containerapp|az webapp|cloud run|cloudrun|\.run\.app|cloud sql|cloudsql|artifact registry|"
    r"container app|containerapps\.io|front door|azurefd\.net|azurewebsites\.net|resource group|"
    r"\bgoogle_[a-z_]{4,}\b|\bazurerm_[a-z_]{4,}\b|-(dev|uat|prod)-[a-z0-9-]{3,}",
    re.IGNORECASE,
)


def _excluded(relative: Path, extra_exclude: list[str], keep: list[str]) -> str | None:
    posix = relative.as_posix()
    name = relative.name.lower()
    # Version control, dependencies and build output are never the prototype's own files, so --keep
    # cannot bring them back. Without this, --keep "*.md" would copy every README under node_modules.
    if {part.lower() for part in relative.parts[:-1]} & RULES[0][1]:
        return RULES[0][0]
    # --exclude beats --keep. An exclusion is a reviewed decision that a file must not reach the agents,
    # so a broad --keep "*.md" must not bring back a document inside a folder that was excluded.
    if any(fnmatch.fnmatch(posix.lower(), pattern.lower()) or fnmatch.fnmatch(name, pattern.lower()) for pattern in extra_exclude):
        return "excluded by you (--exclude)"
    if any(fnmatch.fnmatch(posix.lower(), pattern.lower()) or fnmatch.fnmatch(name, pattern.lower()) for pattern in keep):
        return None
    parents = {part.lower() for part in relative.parts[:-1]}
    for reason, directories, globs in RULES:
        if parents & directories:
            return reason
        if name not in NEVER_EXCLUDED and any(fnmatch.fnmatch(name, pattern.lower()) for pattern in globs):
            return reason
    return None


def snapshot(source: Path, target: Path, extra_exclude: list[str], keep: list[str]) -> dict:
    if target.exists():
        shutil.rmtree(target)
    kept: list[str] = []
    left_out: Counter = Counter()
    examples: dict[str, list[str]] = {}
    for path in sorted(source.rglob("*")):
        if not path.is_file() or path.is_symlink():
            continue
        relative = path.relative_to(source)
        reason = _excluded(relative, extra_exclude, keep)
        if reason is None and path.stat().st_size > MAX_FILE_BYTES:
            reason = "larger than 2 MB"
        if reason:
            left_out[reason] += 1
            examples.setdefault(reason, [])
            if len(examples[reason]) < 6 and not {".git", "node_modules"} & set(relative.parts):
                examples[reason].append(relative.as_posix())
            continue
        destination = target / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, destination)
        kept.append(relative.as_posix())

    to_review = []
    for name in kept:
        text = (target / name).read_text(encoding="utf-8", errors="ignore")
        hits = Counter(match.group(0).lower().strip() for match in LEAK_TERMS.finditer(text))
        if hits:
            to_review.append({"file": name, "mentions": sum(hits.values()), "terms": [term for term, _ in hits.most_common(5)]})
    to_review.sort(key=lambda item: -item["mentions"])
    return {"kept": len(kept), "left_out": dict(left_out), "examples": examples, "to_review": to_review}


def main() -> int:
    parser = argparse.ArgumentParser(description="Make the input snapshot of a real repository.")
    parser.add_argument("--source", required=True, type=Path, help="the real repository; it is only read")
    parser.add_argument("--id", required=True, help="corpus ID, for example A1 or G2")
    parser.add_argument("--exclude", action="append", default=[], metavar="GLOB", help="leave out more files (repeatable)")
    parser.add_argument("--keep", action="append", default=[], metavar="GLOB", help="keep files a default rule would leave out (repeatable)")
    args = parser.parse_args()
    if not args.source.is_dir():
        print(f"not a directory: {args.source}", file=sys.stderr)
        return 2
    home = REPO_ROOT / "corpus" / "real" / args.id
    report = snapshot(args.source.resolve(), home / "repo", args.exclude, args.keep)
    (home / "snapshot.json").write_text(json.dumps({"id": args.id, "exclude": args.exclude, "keep": args.keep, **report}, indent=2), encoding="utf-8")

    print(f"\n{args.id}: kept {report['kept']} files in {home / 'repo'}")
    print("\nLeft out")
    for reason, count in sorted(report["left_out"].items(), key=lambda item: -item[1]):
        print(f"  {count:>6}  {reason}")
        for example in report["examples"].get(reason, []):
            print(f"            {example}")
    print(f"\nKept files that mention infrastructure: {len(report['to_review'])}. Review them before any run.")
    for item in report["to_review"][:25]:
        print(f"  {item['mentions']:>4}  {item['file']}   [{', '.join(item['terms'])}]")
    if len(report["to_review"]) > 25:
        print(f"  ... and {len(report['to_review']) - 25} more, in {home / 'snapshot.json'}")
    print("\nTo leave a file out, run again with --exclude \"<path or glob>\". To keep one, use --keep.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
