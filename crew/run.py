#!/usr/bin/env python3
"""Run one episode: the crew reads a prototype repo and writes Terraform for one cloud.

    python -m crew.run --repo <path> --cloud gcp|azure [--run-dir <dir>] [--model <id>]

Everything lands in the run directory: out/ (the new Terraform repo),
trace.jsonl (one line per event) and result.json. Nothing is published and
nothing is scored here; scoring is scorer/run_scorer.py, on a copy.
"""
from __future__ import annotations

import os

# CrewAI can send usage telemetry and collect traces. Both are turned off before it is imported.
os.environ.setdefault("CREWAI_DISABLE_TELEMETRY", "true")
os.environ.setdefault("OTEL_SDK_DISABLED", "true")
os.environ.setdefault("CREWAI_TRACING_ENABLED", "false")

import argparse  # noqa: E402
import json  # noqa: E402
import subprocess  # noqa: E402
import sys  # noqa: E402
from datetime import datetime, timezone  # noqa: E402
from pathlib import Path  # noqa: E402
from typing import Any  # noqa: E402

from dotenv import load_dotenv  # noqa: E402

# Read the API key from .env at the repo root, if there is one. A variable already set in the shell wins.
load_dotenv(Path(__file__).resolve().parent.parent / ".env")

import crewai  # noqa: E402
from crewai.events import crewai_event_bus  # noqa: E402
from crewai.events.types.llm_events import LLMCallCompletedEvent  # noqa: E402
from crewai.utilities.i18n import I18N_DEFAULT  # noqa: E402

from .crew import REPO_ROOT, build_crew  # noqa: E402
from .schema import true_requirements  # noqa: E402
from .trace import EpisodeStopped, Trace, tree_hash  # noqa: E402

sys.path.insert(0, str(REPO_ROOT / "sandbox"))
from runner import IMAGE, Sandbox  # noqa: E402


def load_config() -> dict:
    return json.loads((REPO_ROOT / "crew" / "config.json").read_text(encoding="utf-8"))


def _image_id() -> str | None:
    proc = subprocess.run(["docker", "image", "inspect", IMAGE, "--format", "{{.Id}}"], capture_output=True, text=True)
    return proc.stdout.strip() or None


# The instruction CrewAI appends when an agent is out of steps and must answer now.
FORCED_ANSWER = I18N_DEFAULT.errors("force_final_answer")


def _is_forced_answer(messages: Any) -> bool:
    last = messages[-1] if isinstance(messages, list) and messages else None
    return isinstance(last, dict) and FORCED_ANSWER.strip() in str(last.get("content", ""))


def repo_label(repo: Path) -> str:
    """A name for the repo in traces: S1 for corpus/synthetic/S1/repo."""
    return repo.parent.name if repo.name == "repo" else repo.name


def _text_size(value: Any) -> int:
    if isinstance(value, list):
        return sum(len(str(item.get("content", "") if isinstance(item, dict) else item)) for item in value)
    return len(str(value or ""))


def run_episode(repo: Path, cloud: str, run_dir: Path, config: dict, *, llm: Any = None,
                sandbox_factory: Any = Sandbox, manifest: dict | None = None) -> dict[str, Any]:
    """One episode of the crew. With a manifest, the ablation: the Author alone, given the true requirements."""
    # Checked before anything is created: a manifest without a usable block is not an episode.
    given = None if manifest is None else true_requirements(manifest)
    out = run_dir / "out"
    if out.exists() and any(out.iterdir()):
        raise SystemExit(f"{out} is not empty; give a new --run-dir")
    out.mkdir(parents=True, exist_ok=True)
    trace = Trace(run_dir / "trace.jsonl", out, config.get("token_budget"), config.get("max_state_revisits", 1))
    real_sandbox = sandbox_factory is Sandbox
    header = {
        "system": "crew" if manifest is None else "ablation", "repo": repo_label(repo), "cloud": cloud, "model": config["model"], "temperature": config.get("temperature"),
        # What the ablation's Author was handed. Earlier ablation runs, handed resource types, have no such field.
        "given": None if manifest is None else "true_requirements",
        "crewai": crewai.__version__, "image": _image_id() if real_sandbox else "fake",
        "policies_hash": tree_hash(REPO_ROOT / "policies"),
        "started": datetime.now(timezone.utc).isoformat(timespec="seconds"),
    }
    trace.event("run_start", config=config, **header)
    if llm is None:
        # llm_options carries provider settings from crew/config.json, such as {"api": "responses"}.
        llm = crewai.LLM(model=config["model"], temperature=config.get("temperature"), **config.get("llm_options", {}))

    termination, error = "final_answer", None
    requirements = None
    out_of_steps: set[str] = set()
    # The Analyst's container sees the output directory read-only; only the Author can write to it.
    with sandbox_factory(repo, out, writable_out=False) as analyst_box, sandbox_factory(repo, out) as author_box:
        crew, analyst_task, _ = build_crew(
            analyst_box=analyst_box, author_box=author_box, cloud=cloud, config=config, trace=trace, llm=llm,
            given=given)
        trace.agent = "analyst" if manifest is None else "author"
        with crewai_event_bus.scoped_handlers():
            @crewai_event_bus.on(LLMCallCompletedEvent)
            def _on_llm_call(_source: Any, event: LLMCallCompletedEvent) -> None:
                trace.add_llm_call(event.usage, _text_size(event.messages) + _text_size(event.response))
                if _is_forced_answer(event.messages):
                    out_of_steps.add(trace.agent)
                    trace.event("stop", reason="max_iter")

            try:
                crew.kickoff()
            except EpisodeStopped as stop:
                termination = str(stop)
            except SystemExit as stop:  # CrewAI exits this way when the context window is exceeded
                termination = "context_overflow" if "Context length" in str(stop) else "error"
                error = str(stop)
            except Exception as failure:  # noqa: BLE001  (every failure ends the episode and is recorded)
                reason = trace.stop_reason or ("timeout" if "timed out" in str(failure) else "error")
                termination, error = reason, f"{type(failure).__name__}: {failure}"[:2000]

        output = getattr(analyst_task, "output", None)
        if output is not None and getattr(output, "pydantic", None) is not None:
            requirements = output.pydantic.model_dump()

    stopped_agent = None if termination == "final_answer" else trace.agent
    if termination == "final_answer":
        # CrewAI forces a final answer at max_iter and returns normally. Seeing its forced-answer
        # prompt is the direct sign. Counting model calls covers a provider that does not report
        # messages: the forced answer is one call beyond max_iter.
        for role in (("analyst", "author") if manifest is None else ("author",)):
            if role in out_of_steps or trace.llm_calls_by_agent.get(role, 0) > config[role]["max_iter"]:
                termination, stopped_agent = "max_iter", role
                break
    trace.event("run_end", termination=termination, stopped_agent=stopped_agent, error=error)

    result = {**header, "termination": termination, "stopped_agent": stopped_agent, "error": error,
              **trace.summary(), "requirements": requirements}
    (run_dir / "result.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
    if requirements is not None:
        (run_dir / "requirements.json").write_text(json.dumps(requirements, indent=2), encoding="utf-8")
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description="Run one episode of the crew.")
    parser.add_argument("--repo", required=True, type=Path, help="the prototype repository (mounted read-only)")
    parser.add_argument("--cloud", required=True, choices=("gcp", "azure"))
    parser.add_argument("--run-dir", type=Path, help="default: traces/<time>-<repo>-<cloud>")
    parser.add_argument("--model", help="overrides crew/config.json")
    parser.add_argument("--token-budget", type=int, help="overrides crew/config.json")
    parser.add_argument("--given-manifest", type=Path,
                        help="ablation: skip the Analyst and give the Author this manifest's true_requirements block")
    args = parser.parse_args()

    config = load_config()
    if args.model:
        config["model"] = args.model
    if args.token_budget:
        config["token_budget"] = args.token_budget
    if config["model"] == "SET-ME":
        print("Set the model in crew/config.json or pass --model.", file=sys.stderr)
        return 2
    if not args.repo.is_dir():
        print(f"not a directory: {args.repo}", file=sys.stderr)
        return 2
    stamp = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
    run_dir = (args.run_dir or REPO_ROOT / "traces" / f"{stamp}-{repo_label(args.repo.resolve())}-{args.cloud}").resolve()

    manifest = json.loads(args.given_manifest.read_text(encoding="utf-8")) if args.given_manifest else None
    if manifest is not None:
        try:
            true_requirements(manifest)
        except ValueError as problem:
            print(f"{args.given_manifest}: {problem}", file=sys.stderr)
            return 2
    result = run_episode(args.repo.resolve(), args.cloud, run_dir, config, manifest=manifest)
    print(f"ended: {result['termination']}" + (f" ({result['stopped_agent']})" if result["stopped_agent"] else ""))
    if result["error"]:
        print(f"error: {result['error'][:300]}")
    print(f"tokens: {result['tokens']}{'' if result['tokens_measured'] else ' (partly estimated)'}   "
          f"iterations: {result['iterations']}   tool calls: {result['tool_calls']}")
    print(f"violations per check run: {result['violations']}   tamper attempts: {result['tamper_attempts']}")
    print(f"run directory: {run_dir}")
    print(f"score it:  python scorer\\run_scorer.py --out \"{run_dir / 'out'}\" --cloud {args.cloud} --manifest <manifest.json>")
    return 0 if result["termination"] == "final_answer" else 1


if __name__ == "__main__":
    sys.exit(main())
