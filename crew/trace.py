"""The trajectory record and the budgets the framework does not provide.

One JSON line per event in trace.jsonl. Tool events are written by our own
tool wrappers, so they do not depend on how the framework reports a step.
The token budget and oscillation detection live here because CrewAI has
neither; when one trips, the next step callback stops the episode.
"""
from __future__ import annotations

import hashlib
import json
import threading
import time
from pathlib import Path
from typing import Any

IGNORED = {".terraform", ".terraform.lock.hcl", ".git"}


class EpisodeStopped(Exception):
    """Raised from the step callback to end the episode. The message is the reason."""


def tree_hash(root: Path) -> str:
    """One hash for every file under root (names and contents), ignoring Terraform's working files."""
    digest = hashlib.sha256()
    if root.is_dir():
        for path in sorted(root.rglob("*")):
            if path.is_file() and not IGNORED.intersection(path.relative_to(root).parts):
                digest.update(path.relative_to(root).as_posix().encode())
                digest.update(b"\0")
                digest.update(path.read_bytes())
                digest.update(b"\0")
    return digest.hexdigest()[:16]


class Trace:
    def __init__(self, path: Path, out: Path, token_budget: int | None, max_state_revisits: int) -> None:
        self.path = path
        self.out = out
        self.token_budget = token_budget
        self.max_state_revisits = max_state_revisits
        self.agent = "setup"
        self.stop_reason: str | None = None
        self.tokens = 0
        self.tokens_measured = True
        self.llm_calls = 0
        self.llm_calls_by_agent: dict[str, int] = {}
        self.steps: dict[str, int] = {}
        self.tool_calls: dict[str, int] = {}
        self.violations: list[int] = []
        self.tamper_attempts = 0
        self.state_revisits = 0
        self._states = [tree_hash(out)]
        self._seen = set(self._states)
        self._started = time.monotonic()
        self._seq = 0
        self._lock = threading.Lock()
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("", encoding="utf-8")

    def event(self, kind: str, **fields: Any) -> None:
        with self._lock:
            self._seq += 1
            record = {"seq": self._seq, "t": round(time.monotonic() - self._started, 2),
                      "agent": fields.pop("agent", self.agent), "kind": kind, **fields}
            with self.path.open("a", encoding="utf-8") as handle:
                handle.write(json.dumps(record, default=str) + "\n")

    # -- the framework's step callback ------------------------------------------------

    def step(self, step: Any) -> None:
        """Called by CrewAI after each step. Records it, then stops the episode if a budget tripped."""
        kind = type(step).__name__
        self.steps[self.agent] = self.steps.get(self.agent, 0) + 1
        if kind != "ToolResult":  # the tool wrapper already recorded the result
            self.event("step", type=kind, tool=getattr(step, "tool", None),
                       thought=str(getattr(step, "thought", "") or "")[:600])
        if self.stop_reason:
            raise EpisodeStopped(self.stop_reason)

    # -- budgets ---------------------------------------------------------------------

    def add_llm_call(self, usage: dict[str, Any] | None, estimated_chars: int = 0) -> None:
        usage = usage or {}
        tokens = usage.get("total_tokens")
        if tokens is None:
            parts = [usage.get(key) for key in ("prompt_tokens", "completion_tokens", "input_tokens", "output_tokens")]
            tokens = sum(part for part in parts if isinstance(part, (int, float))) or None
        measured = tokens is not None
        if not measured:
            tokens = estimated_chars // 4  # rough, and recorded as an estimate
            self.tokens_measured = False
        self.tokens += int(tokens)
        self.llm_calls += 1
        self.llm_calls_by_agent[self.agent] = self.llm_calls_by_agent.get(self.agent, 0) + 1
        self.event("llm", tokens=int(tokens), measured=measured, total_tokens=self.tokens)
        if self.token_budget and self.tokens > self.token_budget and not self.stop_reason:
            self.stop_reason = "token_budget"
            self.event("stop", reason="token_budget", tokens=self.tokens, budget=self.token_budget)

    def note_out_state(self) -> str:
        """Hash the output directory. Returning to an earlier state too often is oscillation."""
        state = tree_hash(self.out)
        if state != self._states[-1]:
            if state in self._seen:
                self.state_revisits += 1
                if self.state_revisits > self.max_state_revisits and not self.stop_reason:
                    self.stop_reason = "oscillation"
                    self.event("stop", reason="oscillation", state=state, revisits=self.state_revisits)
            self._states.append(state)
            self._seen.add(state)
        return state

    def summary(self) -> dict[str, Any]:
        return {
            "tokens": self.tokens, "tokens_measured": self.tokens_measured, "llm_calls": self.llm_calls,
            # One model call is one iteration of the agent's loop. With native tool calling a
            # single call can ask for several tools, so tool calls can outnumber iterations.
            "iterations": self.llm_calls_by_agent, "tool_calls": self.tool_calls, "violations": self.violations,
            "tamper_attempts": self.tamper_attempts, "state_revisits": self.state_revisits,
            "seconds": round(time.monotonic() - self._started, 1),
        }
