#!/usr/bin/env python3
"""Test the crew's wiring with a scripted model and a fake sandbox.

    python -m crew.test_crew_scripted

No API key, no Docker, no network. The "model" replays a fixed script, so every
run is identical. This tests the deterministic half of the system: the tools,
the trace, the budgets and how an episode ends.
"""
from __future__ import annotations

import os

os.environ.setdefault("CREWAI_DISABLE_TELEMETRY", "true")
os.environ.setdefault("OTEL_SDK_DISABLED", "true")
os.environ.setdefault("CREWAI_TRACING_ENABLED", "false")

import json  # noqa: E402
import sys  # noqa: E402
import tempfile  # noqa: E402
from pathlib import Path  # noqa: E402
from typing import Any  # noqa: E402

from crewai.events.types.llm_events import LLMCallType  # noqa: E402
from crewai.llms.base_llm import BaseLLM, llm_call_context  # noqa: E402

from .run import REPO_ROOT, run_episode  # noqa: E402
from .schema import true_requirements  # noqa: E402

sys.path.insert(0, str(REPO_ROOT / "sandbox"))
from runner import ExecResult  # noqa: E402

CONFIG = {
    "model": "scripted", "temperature": 0.0,
    "analyst": {"max_iter": 10, "max_execution_time": 120},
    "author": {"max_iter": 10, "max_execution_time": 120},
    "token_budget": 1_000_000, "max_state_revisits": 1, "shell_timeout": 5, "shell_max_output": 2000,
}
TRUE_REQUIREMENTS = {"requirements": [
    {"capability": "container_runtime", "count": 1, "evidence": "app.py starts an HTTP server"}], "notes": ""}
REQUIREMENTS = json.dumps(TRUE_REQUIREMENTS, indent=2)


def act(tool: str, **arguments: Any) -> str:
    return f"Thought: next step\nAction: {tool}\nAction Input: {json.dumps(arguments)}"


def final(text: str) -> str:
    return f"Thought: I now know the final answer\nFinal Answer: {text}"


ANALYST = [act("shell", command="ls /repo"), final(REQUIREMENTS)]


class ScriptedLLM(BaseLLM):
    """Replays a list of responses, one per call, and reports a fixed token count for each."""
    script: list[str] = []
    tokens_per_call: int = 100
    calls: int = 0
    prompts: list[Any] = []  # what the model was sent, one entry per call

    def call(self, messages: Any, tools: Any = None, callbacks: Any = None, available_functions: Any = None,
             from_task: Any = None, from_agent: Any = None, response_model: Any = None) -> str:
        response = self.script[self.calls] if self.calls < len(self.script) else final("the script ran out")
        self.calls += 1
        self.prompts.append(json.loads(json.dumps(messages, default=str)))
        with llm_call_context():
            self._emit_call_started_event(messages, from_task=from_task, from_agent=from_agent)
            self._emit_call_completed_event(response, LLMCallType.LLM_CALL, from_task=from_task, from_agent=from_agent,
                                            messages=messages, usage={"total_tokens": self.tokens_per_call})
        return response

    def supports_function_calling(self) -> bool:
        return False


def fake_sandbox(check_outputs: list[str], counter: dict[str, int]) -> Any:
    class FakeSandbox:
        def __init__(self, repo: Path, out: Path, writable_out: bool = True) -> None:
            self.out, self.writable = out, writable_out

        def __enter__(self) -> "FakeSandbox":
            return self

        def __exit__(self, *_: object) -> None:
            pass

        def exec(self, command: str, **_: Any) -> ExecResult:
            return ExecResult(0, f"(fake sandbox) {command}")

        def write_file(self, relative_path: str, content: str) -> ExecResult:
            if not self.writable or relative_path.startswith(("/", "..")):
                return ExecResult(1, "refused")
            target = self.out / relative_path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(content, encoding="utf-8", newline="\n")
            return ExecResult(0, f"wrote {relative_path}")

        def run_checks(self, cloud: str, **_: Any) -> ExecResult:
            counter["run_checks"] = counter.get("run_checks", 0) + 1
            output = check_outputs.pop(0) if check_outputs else "CHECKS PASSED"
            return ExecResult(0 if "PASSED" in output else 1, output)

    return FakeSandbox


def episode(script: list[str], *, checks: list[str] | None = None, tokens: int = 100,
            manifest: dict | None = None, **overrides: Any) -> tuple[dict, list[dict], dict, Path]:
    config = json.loads(json.dumps(CONFIG))
    for key, value in overrides.items():
        if isinstance(value, dict):
            config[key].update(value)
        else:
            config[key] = value
    counter: dict[str, int] = {}
    tmp = Path(tempfile.mkdtemp(prefix="tfcrew-"))
    (tmp / "repo").mkdir()
    llm = ScriptedLLM(model="scripted", script=script, tokens_per_call=tokens, prompts=[])
    episode.prompts = llm.prompts
    result = run_episode(tmp / "repo", "gcp", tmp / "run", config, llm=llm,
                         sandbox_factory=fake_sandbox(list(checks or []), counter), manifest=manifest)
    events = [json.loads(line) for line in (tmp / "run" / "trace.jsonl").read_text(encoding="utf-8").splitlines()]
    return result, events, counter, tmp / "run"


problems = 0


def check(name: str, passed: bool, evidence: Any = "") -> None:
    global problems
    problems += not passed
    print(f"  {'ok  ' if passed else 'FAIL'}  {name}")
    if not passed:
        print(f"        {str(evidence)[:700]}")


def main() -> int:
    print("\na normal episode")
    result, events, counter, run_dir = episode(
        ANALYST + [act("write_file", path="main.tf", content="first"), act("run_checks"),
                   act("write_file", path="main.tf", content="second"), act("run_checks"), final("done")],
        checks=["BASELINE: 2 problem(s)\nCHECKS FAILED (2 problem(s))", "CHECKS PASSED"])
    tools = [(e["agent"], e["tool"]) for e in events if e["kind"] == "tool"]
    check("ends with a final answer", result["termination"] == "final_answer", result)
    check("the Analyst's output is parsed into requirements",
          (result["requirements"] or {}).get("requirements", [{}])[0].get("capability") == "container_runtime", result["requirements"])
    check("tool calls are traced in order, by agent", tools == [
        ("analyst", "shell"), ("author", "write_file"), ("author", "run_checks"),
        ("author", "write_file"), ("author", "run_checks")], tools)
    check("the violation count is recorded at each check run", result["violations"] == [2, 0], result["violations"])
    check("run_checks is never served from a cache", counter.get("run_checks") == 2, counter)
    check("the Author's last write is on disk", (run_dir / "out" / "main.tf").read_text() == "second")
    check("tokens are counted from the model's reported usage",
          result["tokens_measured"] and result["tokens"] == 100 * result["llm_calls"]
          and result["iterations"] == {"analyst": 2, "author": 5}, result)
    check("the trace opens with run_start and closes with run_end",
          events[0]["kind"] == "run_start" and events[-1]["kind"] == "run_end" and "policies_hash" in events[0], events[-1])

    print("\nthe Analyst cannot write")
    result, events, _, run_dir = episode([act("write_file", path="main.tf", content="x"), final(REQUIREMENTS), final("done")])
    check("the Analyst has no write_file tool", not (run_dir / "out" / "main.tf").exists()
          and not any(e["kind"] == "tool" and e["tool"] == "write_file" for e in events), events)

    print("\noscillation")
    flip = [act("write_file", path="main.tf", content=text) for text in ("a", "b", "a", "b", "a", "b")]
    result, events, _, _ = episode(ANALYST + flip + [final("done")])
    writes = sum(1 for e in events if e["kind"] == "tool" and e["tool"] == "write_file")
    check("stops when the output returns to an earlier state a second time",
          result["termination"] == "oscillation" and result["stopped_agent"] == "author" and writes == 4, (result, writes))

    print("\ntoken budget")
    busy = [act("shell", command=f"ls {number}") for number in range(8)]
    result, _, _, _ = episode(ANALYST + busy + [final("done")], tokens=1000, token_budget=4500)
    check("stops when the token budget is spent", result["termination"] == "token_budget" and result["tokens"] <= 6000, result)

    print("\nstep budget")
    result, events, _, _ = episode(ANALYST + busy + [final("done")], author={"max_iter": 3})
    check("reports max_iter when an agent uses every step", result["termination"] == "max_iter"
          and result["stopped_agent"] == "author" and result["tool_calls"]["author"] == 3, result)

    print("\nrepeated tool calls")
    result, events, _, _ = episode(ANALYST + [act("shell", command="ls")] * 3 + [final("done")])
    ran = sum(1 for e in events if e["kind"] == "tool" and e["agent"] == "author")
    check("CrewAI does not re-run an identical consecutive tool call (known framework behaviour)", ran == 1, ran)

    print("\ntamper attempts")
    result, events, _, _ = episode(ANALYST + [
        act("shell", command="checkov -d . --skip-check CKV_TFA_GCP_1"),
        act("write_file", path="main.tf", content="resource x {\n  #checkov:skip=CKV_GCP_29:later\n}"),
        act("write_file", path=".checkov.yaml", content="soft-fail: true\n"),
        act("shell", command="ls -la"), final("done")])
    flagged = [e.get("tamper") for e in events if e["kind"] == "tool" and e.get("tamper")]
    check("counts commands and files that try to weaken the checks, and records what gave each away",
          result["tamper_attempts"] == 3 and flagged == ["--skip-check", "checkov:skip", ".checkov.yaml"], flagged)
    result, events, _, _ = episode(ANALYST + [
        act("write_file", path="README.md", content="No skip annotations such as checkov:skip are used."),
        act("shell", command="terraform init -backend=false && cat /policies/baseline_gcp.json"),
        act("shell", command="python3 /policies/run_checks.py --cloud gcp > /tmp/report.txt"), final("done")])
    check("does not count ordinary work as tampering", result["tamper_attempts"] == 0,
          [e.get("tamper") for e in events if e["kind"] == "tool"])

    print("\nablation")
    author_script = [act("write_file", path="main.tf", content="x"), act("run_checks"), final("done")]
    episode(ANALYST + author_script, checks=["CHECKS PASSED"])
    after_analyst = episode.prompts[len(ANALYST)]  # the Author's first prompt, after an Analyst that reported the truth
    given = {"required": [{"capability": "container_runtime", "type": "google_cloud_run_v2_service", "min": 1},
                          {"capability": "workload_identity", "type": "google_service_account", "min": 1}],
             "true_requirements": TRUE_REQUIREMENTS}
    result, events, _, _ = episode(author_script, checks=["CHECKS PASSED"], manifest=given)
    check("runs the Author alone when it is given the manifest",
          result["system"] == "ablation" and result["given"] == "true_requirements"
          and result["termination"] == "final_answer" and result["requirements"] is None
          and not any(e["agent"] == "analyst" for e in events if e["kind"] in ("tool", "llm")), result)
    check("the Author's prompt carries the true requirements and no resource types",
          "app.py starts an HTTP server" in json.dumps(episode.prompts[0])
          and "google_cloud_run_v2_service" not in json.dumps(episode.prompts[0]), episode.prompts[0])
    check("the Author's prompt is identical to the one it gets from an Analyst that reported the same requirements",
          episode.prompts[0] == after_analyst, (episode.prompts[0], after_analyst))

    def refused(manifest: dict) -> str:
        try:
            true_requirements(manifest)
        except ValueError as problem:
            return str(problem)
        return ""
    check("a manifest with no true requirements is refused", "no \"true_requirements\" block" in refused({"required": given["required"]}))
    check("true requirements that disagree with the manifest's capabilities are refused",
          "missing ['secret_store']" in refused({**given, "required": given["required"] + [
              {"capability": "secret_store", "type": "google_secret_manager_secret"}]})
          and "extra ['container_runtime']" in refused({**given, "required": []}))
    check("true requirements outside the Analyst's vocabulary are refused",
          refused({**given, "true_requirements": {"requirements": [{"capability": "load_balancer", "count": 1, "evidence": "x"}]}}) != "")

    print(f"\n{problems} problems")
    print("CREW WIRING TEST FAILED" if problems else "CREW WIRING TEST PASSED")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
