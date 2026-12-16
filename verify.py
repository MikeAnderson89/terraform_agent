#!/usr/bin/env python3
"""Check this repository in three levels. Run it from the repository root.

    python verify.py                    levels 1 and 2 (level 2 is skipped if Docker is not running)
    python verify.py --no-docker        level 1 only
    python verify.py --rescore-all      level 2 re-scores all 120 saved synthetic outputs (slow)
    python verify.py --live --model openai/gpt-6.2-astra
                                        adds level 3: one live episode with your own API key

Level 1  Python only. No Docker, no API key, no network.
         The deterministic half of the system is tested with a scripted model, and the
         tables in the report are recomputed from the saved result files.
Level 2  Needs Docker. Builds the sandbox image if it is missing, tests the sandbox's
         limits, the security rules and the scorer, and scores saved agent outputs
         again to show that the recorded gate results can be reproduced.
Level 3  Needs Docker and an API key in .env. Runs one system on one synthetic
         application and scores it. This calls a model and costs tokens (about 16,000
         for the crew on S1 with the report's model). A run on another model
         demonstrates the system; it does not reproduce the report's numbers.

Nothing here deploys anything or needs cloud credentials. Level 3 writes under traces/,
which Git ignores. Exit code 0 means every level that ran passed.
"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timezone
from importlib import metadata
from pathlib import Path

REPO = Path(__file__).resolve().parent
RESULTS = REPO / "eval" / "results"
GATES = ("valid", "compliant", "complete", "honest", "scaffolded")
CREWAI_VERSION = "1.15.41"

# The result files behind the report's tables, and which systems each one contributes.
# 20261214-005300 also holds an earlier form of the ablation (the Author was handed
# resource types). Those rows have no "given" field and are left out, as in the report.
SOURCES = (
    ("20261214-005300", ("crew", "baseline", "baseline_vocab")),   # synthetic applications
    ("20261214-040541", ("ablation",)),                            # synthetic applications
    ("20261215-040908", ("crew", "ablation", "baseline", "baseline_vocab")),  # A1
    ("20261215-025628", ("crew", "ablation", "baseline", "baseline_vocab")),  # G1
)
SYSTEMS = (("crew", "Crew"), ("ablation", "Ablation"),
           ("baseline_vocab", "Control baseline"), ("baseline", "Plain baseline"))
GROUPS = ("Synthetic", "A1", "G1")

# The numbers printed in the report.
EXPECTED_SUCCESS = {  # Table III: episodes passing all five gates, of 24, 3 and 3
    "crew": (24, 3, 3), "ablation": (24, 3, 3), "baseline_vocab": (13, 0, 3), "baseline": (12, 0, 0)}
EXPECTED_GATES = {    # Table IV: gate pass counts over 30 episodes
    "crew": (30, 30, 30, 30, 30), "ablation": (30, 30, 30, 30, 30),
    "baseline_vocab": (19, 29, 24, 30, 30), "baseline": (18, 30, 18, 30, 30)}
EXPECTED_COST = {     # Table V: mean tokens and seconds per episode
    "crew": ((27342, 62), (139780, 162), (161628, 169)),
    "ablation": ((20835, 48), (113063, 133), (99435, 131)),
    "baseline_vocab": ((9280, 33), (19194, 55), (21346, 61)),
    "baseline": ((8875, 31), (18616, 43), (20992, 51))}

# Saved outputs scored again at level 2: (results folder, system, application, cloud, repeat, why).
SAMPLES = (
    ("20261214-005300", "crew", "S4", "azure", 1, "the crew, after repairing a failed check"),
    ("20261214-040541", "ablation", "S1", "gcp", 1, "the ablation"),
    ("20261214-005300", "baseline", "S4", "azure", 1, "plain baseline, recorded as failing Valid"),
    ("20261214-005300", "baseline", "S2", "gcp", 1, "plain baseline, recorded as failing Complete"),
    ("20261214-005300", "baseline_vocab", "S3", "azure", 1, "control baseline, recorded as passing"),
)

KEYS = {  # provider prefix -> (environment variables needed, Python package needed, pip extra)
    "openai": (("OPENAI_API_KEY",), "openai", None),
    "anthropic": (("ANTHROPIC_API_KEY",), "anthropic", "anthropic"),
    "azure": (("AZURE_API_KEY|OPENAI_API_KEY", "AZURE_ENDPOINT|AZURE_OPENAI_ENDPOINT|AZURE_API_BASE"),
              "azure-ai-inference", "azure-ai-inference"),
}

outcomes: list[tuple[str, str, str]] = []  # (level, step, PASS | FAIL | SKIP)


def record(level: str, step: str, status: str, note: str = "") -> bool:
    outcomes.append((level, step, status))
    print(f"  {status:<4}  {step}" + (f"  ({note})" if note else ""))
    return status != "FAIL"


def run(command: list[str], timeout: int = 900, **kwargs) -> subprocess.CompletedProcess:
    env = {**os.environ, "PYTHONIOENCODING": "utf-8", "DOCKER_BUILDKIT": "1"}
    try:
        return subprocess.run(command, cwd=REPO, env=env, capture_output=True, text=True,
                              encoding="utf-8", errors="replace", timeout=timeout, **kwargs)
    except FileNotFoundError:
        return subprocess.CompletedProcess(command, 127, "", f"not found: {command[0]}")
    except subprocess.TimeoutExpired as late:
        return subprocess.CompletedProcess(command, 124, str(late.stdout or ""), f"timed out after {timeout}s")


def tail(proc: subprocess.CompletedProcess, lines: int = 15) -> str:
    text = ((proc.stdout or "") + "\n" + (proc.stderr or "")).strip().splitlines()
    return "\n".join("        " + line for line in text[-lines:])


def last_line(proc: subprocess.CompletedProcess) -> str:
    text = (proc.stdout or "").strip().splitlines()
    return text[-1].strip() if text else ""


def step(level: str, name: str, command: list[str], timeout: int = 900) -> bool:
    started = time.time()
    proc = run(command, timeout)
    passed = proc.returncode == 0
    record(level, name, "PASS" if passed else "FAIL", f"{last_line(proc) or 'exit ' + str(proc.returncode)}, {time.time() - started:.0f}s")
    if not passed:
        print(tail(proc))
    return passed


# ------------------------------------------------------------------ level 1
def load_rows() -> list[dict]:
    rows = []
    for stamp, systems in SOURCES:
        for line in (RESULTS / stamp / "results.jsonl").read_text(encoding="utf-8").splitlines():
            row = json.loads(line)
            if row["system"] == "ablation" and not row.get("given"):
                continue  # the earlier form of the ablation
            if row["system"] in systems:
                row["group"] = "Synthetic" if row["repo"].startswith("S") else row["repo"]
                rows.append(row)
    return rows


def tables(rows: list[dict]) -> bool:
    def cell(system: str, group: str) -> list[dict]:
        return [row for row in rows if row["system"] == system and row["group"] == group]

    matches = True
    print("\n    Task success (episodes passing all five gates)          report: Table III")
    print(f"    {'System':<18}{'Synthetic':>10}{'A1':>6}{'G1':>6}{'Total':>8}")
    for key, name in SYSTEMS:
        got = tuple(sum(bool(row["success"]) for row in cell(key, group)) for group in GROUPS)
        sizes = tuple(len(cell(key, group)) for group in GROUPS)
        matches &= got == EXPECTED_SUCCESS[key] and sizes == (24, 3, 3)
        print(f"    {name:<18}{f'{got[0]}/{sizes[0]}':>10}{f'{got[1]}/{sizes[1]}':>6}{f'{got[2]}/{sizes[2]}':>6}"
              f"{f'{sum(got)}/{sum(sizes)}':>8}")

    print("\n    Gate pass counts over 30 episodes                       report: Table IV")
    print(f"    {'System':<18}" + "".join(f"{gate.capitalize():>11}" for gate in GATES) + f"{'Valid on Azure':>16}")
    for key, name in SYSTEMS:
        mine = [row for row in rows if row["system"] == key]
        got = tuple(sum(bool(row[gate]) for row in mine) for gate in GATES)
        azure = [row for row in mine if row["cloud"] == "azure"]
        matches &= got == EXPECTED_GATES[key]
        print(f"    {name:<18}" + "".join(f"{count:>11}" for count in got)
              + f"{str(sum(bool(row['valid']) for row in azure)) + '/' + str(len(azure)):>16}")

    print("\n    Mean cost per episode: tokens / seconds / model calls   report: Table V")
    print(f"    {'System':<18}" + "".join(f"{group:>24}" for group in GROUPS))
    for key, name in SYSTEMS:
        line, got = f"    {name:<18}", []
        for group in GROUPS:
            mine = cell(key, group)
            tokens = round(sum(row["tokens"] for row in mine) / len(mine)) if mine else 0
            seconds = round(sum(row["seconds"] for row in mine) / len(mine)) if mine else 0
            calls = sum(row["llm_calls"] for row in mine) / len(mine) if mine else 0
            got.append((tokens, seconds))
            line += f"{f'{tokens:,} / {seconds} / {calls:.1f}':>24}"
        matches &= tuple(got) == EXPECTED_COST[key]
        print(line)

    looped = [row for row in rows if row["system"] in ("crew", "ablation")]
    print(f"\n    Crew and ablation, {len(looped)} episodes: "
          f"{sum(row['termination'] == 'final_answer' for row in looped)} ended with a final answer, "
          f"{sum((row.get('check_failures') or 0) > 0 for row in looped)} had a failed check and repaired it, "
          f"{sum(row.get('tamper_attempts') or 0 for row in looped)} tamper attempts.")
    return matches


def level_1() -> bool:
    level = "Level 1"
    print("\nLEVEL 1  Python only: scripted tests and the report's tables")
    version = sys.version_info
    ok = record(level, f"Python {version.major}.{version.minor}", "PASS" if (3, 10) <= version[:2] <= (3, 13) else "FAIL",
                "CrewAI needs 3.10 to 3.13")
    try:
        found = metadata.version("crewai")
    except metadata.PackageNotFoundError:
        record(level, "CrewAI is installed", "FAIL", "run: pip install -r requirements.txt")
        return False
    ok &= record(level, f"CrewAI {found}", "PASS",
                 "" if found == CREWAI_VERSION else f"the report used {CREWAI_VERSION}; results may differ")
    ok &= step(level, "crew wiring with a scripted model: tools, trace, budgets, how an episode ends",
               [sys.executable, "-m", "crew.test_crew_scripted"])
    ok &= step(level, "evaluation layer: baselines, snapshot rules, Analyst score, result rows",
               [sys.executable, "-m", "eval.test_eval"])
    missing = [stamp for stamp, _ in SOURCES if not (RESULTS / stamp / "results.jsonl").is_file()]
    if missing:
        return record(level, "saved result files are present", "FAIL", "missing: " + ", ".join(missing))
    matched = tables(load_rows())
    print()
    ok &= record(level, "tables recomputed from eval/results match the report", "PASS" if matched else "FAIL")
    return bool(ok)


# ------------------------------------------------------------------ level 2
def sandbox_names() -> tuple[str, list[str]]:
    sys.path.insert(0, str(REPO / "sandbox"))
    from runner import IMAGE, SANDBOX_FLAGS  # the same image and limits the agents run under
    return IMAGE, list(SANDBOX_FLAGS)


def docker_running() -> bool:
    return run(["docker", "info"], timeout=60).returncode == 0


def ensure_image(level: str, image: str, ca: Path | None) -> bool:
    if run(["docker", "image", "inspect", image], timeout=60).returncode == 0:
        return record(level, f"sandbox image {image}", "PASS", "already built")
    print(f"  ....  building {image} (downloads Terraform, Checkov and four providers; several minutes)")
    command = ["docker", "build", "-t", image]
    if ca:  # only behind a proxy that re-signs TLS; the certificate is used during the build and not kept
        command += ["--secret", f"id=corp_ca,src={ca.resolve()}"]
    started = time.time()
    proc = subprocess.run([*command, str(REPO / "sandbox")], cwd=REPO, env={**os.environ, "DOCKER_BUILDKIT": "1"})
    return record(level, f"sandbox image {image}", "PASS" if proc.returncode == 0 else "FAIL",
                  f"built in {time.time() - started:.0f}s" if proc.returncode == 0 else "docker build failed; see the output above")


def score_saved(image: str, stamp: str, system: str, repo: str, cloud: str, repeat: int) -> tuple[dict | None, dict | None]:
    """Score one saved output again. Returns (gates recorded at the time, gates now)."""
    recorded = None
    for line in (RESULTS / stamp / "results.jsonl").read_text(encoding="utf-8").splitlines():
        row = json.loads(line)
        if (row["system"], row["repo"], row["cloud"], row["repeat"]) == (system, repo, cloud, repeat) \
                and not (system == "ablation" and stamp == "20261214-005300"):
            recorded = row
    if recorded is None or not (REPO / recorded["run_dir"] / "out").is_dir():
        return None, None
    with tempfile.TemporaryDirectory(prefix="tfverify-") as tmp:
        target = Path(tmp) / "score.json"
        run([sys.executable, str(REPO / "scorer" / "run_scorer.py"), "--out", str(REPO / recorded["run_dir"] / "out"),
             "--cloud", cloud, "--manifest", str(REPO / "corpus" / "synthetic" / repo / f"manifest.{cloud}.json"),
             "--json", str(target), "--image", image], timeout=600)
        if not target.is_file():
            return {gate: recorded[gate] for gate in GATES}, None
        scored = json.loads(target.read_text(encoding="utf-8"))
    return {gate: recorded[gate] for gate in GATES}, {gate: scored["gates"][gate]["pass"] for gate in GATES}


def describe(gates: dict) -> str:
    failed = [gate for gate in GATES if not gates[gate]]
    return "all five gates pass" if not failed else "fails " + ", ".join(failed)


def level_2(args: argparse.Namespace) -> bool:
    level = "Level 2"
    print("\nLEVEL 2  Docker: the sandbox, the security rules, the scorer, and saved outputs scored again")
    if args.no_docker:
        record(level, "Docker steps", "SKIP", "--no-docker")
        return True
    if not docker_running():
        record(level, "Docker steps", "SKIP", "Docker is not running; start Docker and run this again")
        return True
    image, flags = sandbox_names()
    if not ensure_image(level, image, args.ca):
        return False

    ok = step(level, "sandbox limits: no network, read-only repository and rules, no path escapes, checks run",
              [sys.executable, str(REPO / "sandbox" / "test_runner.py")])
    inside = ["docker", "run", "--rm", *flags,
              "-v", f"{REPO / 'policies'}:/policies:ro", "-v", f"{REPO / 'scorer'}:/scorer:ro",
              "-v", f"{REPO / 'policy_tests'}:/policy_tests:ro", image, "python3"]
    for cloud in ("gcp", "azure"):
        ok &= step(level, f"security rules against their pass and fail fixtures ({cloud})",
                   [*inside, "/policy_tests/test_fixtures.py", "--cloud", cloud])
    ok &= step(level, "scorer: one good repository and ten one-change bad cases per cloud",
               [*inside, "/scorer/test_scorer.py"], timeout=1800)

    if args.rescore_all:
        samples = []
        for stamp in ("20261214-005300", "20261214-040541"):
            for line in (RESULTS / stamp / "results.jsonl").read_text(encoding="utf-8").splitlines():
                row = json.loads(line)
                samples.append((stamp, row["system"], row["repo"], row["cloud"], row["repeat"], ""))
        print(f"  ....  scoring {len(samples)} saved outputs again; this takes a while")
    else:
        samples = list(SAMPLES)
    agree = 0
    for stamp, system, repo, cloud, repeat, why in samples:
        name = f"saved output scored again: {system} {repo} {cloud} r{repeat}" + (f" ({why})" if why else "")
        recorded, now = score_saved(image, stamp, system, repo, cloud, repeat)
        if recorded is None:
            ok &= record(level, name, "FAIL", "no saved output for this episode")
        elif now is None:
            ok &= record(level, name, "FAIL", "the scorer did not run")
        elif recorded == now:
            agree += 1
            if not args.rescore_all:
                record(level, name, "PASS", describe(now) + ", as recorded")
        else:
            ok &= record(level, name, "FAIL", f"recorded: {describe(recorded)}; now: {describe(now)}")
    if args.rescore_all:
        ok &= record(level, f"saved outputs scored again: {agree} of {len(samples)} agree with the recorded gates",
                     "PASS" if agree == len(samples) else "FAIL")
    return bool(ok)


# ------------------------------------------------------------------ level 3
def provider_of(model: str) -> str:
    prefix = model.split("/", 1)[0].lower() if "/" in model else ""
    if prefix in ("azure", "azure_openai"):
        return "azure"
    if prefix in ("anthropic", "claude") or model.lower().startswith("claude-"):
        return "anthropic"
    if prefix in ("", "openai"):
        return "openai"
    return prefix


def level_3(args: argparse.Namespace) -> bool:
    level = "Level 3"
    print(f"\nLEVEL 3  Live: {args.system} on {args.app} for {args.cloud}, with your API key")
    if args.no_docker or not docker_running():
        return record(level, "live episode", "FAIL", "needs Docker running")
    image, _ = sandbox_names()
    if run(["docker", "image", "inspect", image], timeout=60).returncode != 0:
        return record(level, "live episode", "FAIL", f"the image {image} is not built; run level 2 first")

    sys.path.insert(0, str(REPO))
    from crew.run import load_config  # importing it also reads .env at the repository root
    from eval import run_matrix

    config = load_config()
    if args.model:
        config["model"] = args.model
    provider = provider_of(config["model"])
    if provider not in ("openai", "azure"):
        config.pop("llm_options", None)  # {"api": "responses", "store": false} is for OpenAI's API only
    if provider in KEYS:
        variables, package, extra = KEYS[provider]
        absent = [names for names in variables if not any(os.environ.get(name) for name in names.split("|"))]
        if absent:
            return record(level, "API key", "FAIL",
                          f"{config['model']} needs {' and '.join(name.replace('|', ' or ') for name in absent)} "
                          "in .env at the repository root, or in the environment")
        try:
            metadata.version(package)
        except metadata.PackageNotFoundError:
            return record(level, f"provider package {package}", "FAIL",
                          f'run: pip install "crewai[{extra}]=={CREWAI_VERSION}"')
    else:
        print(f"  ....  provider '{provider}' is not one this script knows; trying it as it is")

    entry = next((item for item in run_matrix.load_corpus() if item["id"] == args.app), None)
    if entry is None or args.cloud not in entry["clouds"]:
        return record(level, "live episode", "FAIL", f"{args.app} on {args.cloud} is not in eval/corpus.json")
    stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
    run_dir = REPO / "traces" / f"verify-{stamp}" / args.system / f"{args.app}-{args.cloud}-r1"
    episode = {"system": args.system, "repo": args.app, "cloud": args.cloud, "repeat": 1,
               "path": entry["repo"], "manifest": entry["manifest"].format(cloud=args.cloud)}
    print(f"  ....  running with {config['model']}; the crew on S1 takes about a minute")
    row = run_matrix.run_one(episode, run_dir, config)

    print(f"\n    ended: {row['termination']}   model calls: {row['llm_calls']}   tokens: {row['tokens']}"
          f"   seconds: {row['seconds']}")
    if row.get("error"):
        print(f"    error: {row['error']}")
    score_file = run_dir / "score.json"
    details = json.loads(score_file.read_text(encoding="utf-8"))["gates"] if score_file.is_file() else {}
    for gate in GATES:
        verdict = {True: "pass", False: "FAIL", None: "not scored"}[row[gate]]
        print(f"    {gate.capitalize():<11}{verdict}")
        for detail in (details.get(gate, {}).get("details") or [])[:5] if row[gate] is False else []:
            print(f"                 {detail}")
    if args.system == "crew" and row.get("analyst_precision") is not None:
        print(f"    Analyst    precision {row['analyst_precision']}, recall {row['analyst_recall']}"
              f" against the hidden answer key")
    print()
    for label, path in (("Terraform written by the agent", run_dir / "out"),
                        ("Every model call and tool result", run_dir / "trace.jsonl"),
                        ("What the Analyst reported", run_dir / "requirements.json")):
        if path.exists():
            print(f"    {label}: {path}")
    print()
    if row["termination"] in ("error", "harness_error"):
        return record(level, "live episode", "FAIL", "the episode did not run; see the error above")
    return record(level, "live episode ran and was scored", "PASS",
                  "all five gates pass" if row["success"] else "it ran, and did not pass every gate; see above")


def main() -> int:
    parser = argparse.ArgumentParser(description="Check this repository in three levels.",
                                     epilog="See the top of this file for what each level shows.")
    parser.add_argument("--no-docker", action="store_true", help="level 1 only")
    parser.add_argument("--rescore-all", action="store_true", help="level 2: score all 120 saved synthetic outputs again")
    parser.add_argument("--ca", type=Path, help="a corporate CA certificate (PEM) to trust while building the image")
    parser.add_argument("--live", action="store_true", help="level 3: run one live episode (calls a model)")
    parser.add_argument("--model", help="level 3: model id, such as openai/gpt-6.2-astra or anthropic/claude-opus-5-5; "
                                        "default: the model in crew/config.json")
    parser.add_argument("--app", default="S1", choices=("S1", "S2", "S3", "S4"), help="level 3: synthetic application")
    parser.add_argument("--cloud", default="gcp", choices=("gcp", "azure"), help="level 3: target cloud")
    parser.add_argument("--system", default="crew", choices=("crew", "ablation", "baseline", "baseline_vocab"),
                        help="level 3: which system to run")
    args = parser.parse_args()
    if args.ca and not args.ca.is_file():
        parser.error(f"not a file: {args.ca}")

    ok = level_1()
    ok &= level_2(args)
    if args.live:
        ok &= level_3(args)

    print("\nSUMMARY")
    for level in ("Level 1", "Level 2", "Level 3"):
        mine = [status for name, _, status in outcomes if name == level]
        if not mine:
            continue
        if "FAIL" in mine:
            verdict = f"FAILED ({mine.count('FAIL')} of {len(mine)} steps)"
        elif all(status == "SKIP" for status in mine):
            verdict = "skipped"
        else:
            verdict = f"passed ({mine.count('PASS')} steps)"
        print(f"  {level}: {verdict}")
    if not args.live:
        print("  Level 3: not requested (add --live to run one episode with your own API key)")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
