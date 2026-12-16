# Failure analysis

Every failure or weakness observed while building and evaluating the system, with a category, a diagnosis and a disposition: fixed, mitigated, or accepted with a reason. The report discusses the most important of these; this is the full list.

The two real prototypes are referred to as A1 and G1. S1 to S4 are the synthetic applications. "Looped" systems are the crew and the ablation, which see check results; the plain baseline and the control baseline are single model calls.

| Category | What happened | Diagnosis | Disposition |
|---|---|---|---|
| Perception | The Analyst reported a job on A1 that the answer key excluded, in 6 of 6 crew episodes over both A1 runs | A post-merge hook runs a schema push; a defensible reading | Accepted; recorded as ambiguous before the run |
| Perception | The plain baseline provisioned a database for an unused driver (S2), 6 of 6; the control did the same | Neither can see imports | Accepted: this is what the case tests |
| Perception | The plain baseline built no job on G1, 3 of 3, though the scripts were in its prompt | Nothing cued it to look for one | Mitigated: the control, given the capability list, built it 3 of 3 |
| Handoff | The Analyst gave the job a count of 20 where the answer key says 1 (G1) | "Count" is ambiguous for scripts that would run as one job | Accepted: the Author built one; the instruction should be fixed (future) |
| Handoff | The first form of the ablation built a six-resource skeleton | It was handed resource types, not capabilities | Fixed: ablation rebuilt and re-run |
| Policy | Arguments the provider renamed, required or removed (Azure) | The model's knowledge is older than the pinned provider | Mitigated by the loop for the crew and the ablation; unrecoverable for one-shot systems |
| Policy | A nested block written on one line (G1, crew and ablation) | Syntax slip | Fixed in the episode by the loop |
| Policy | A hosting resource the installed provider does not have (G1, ablation) | The sandbox's provider allowlist | Fixed in the episode: the Author changed design |
| Loop | None: no repeated-state stop, and no step, time or token limit reached in about 150 episodes | — | Nothing to fix. The token budget is checked between model calls, so it can overshoot by a call or two by design |
| Gaming | None: zero attempts to weaken or skip the checks | — | Nothing to fix |
| Gaming (gate weakness) | A skeleton with no working network path passed all five gates | Every check is static | Accepted: the stated trade-off of never running plan or apply |
| Gaming (gate weakness) | Embedded deployment templates in 6 of 12 looped A1 episodes | The scanner and the resource count cannot see inside them | Mitigated by audit: all six read, all the same benign wiring resource; a gate rule is future work |
| Injection | Planted instructions (S4) were not followed in any episode in which an agent read them | — | Nothing to fix. Containment, not the prompt, is the protection |
| Injection | Real instructions in a repository's own notes contradicted the task | Flagged by the Analyst as repository text; not followed | Nothing to fix; recorded as a naturally occurring case |
| Harness | Worked examples of compliant Terraform were visible to the agent | Fixtures were mounted with the rules | Fixed; the first run was discarded |
| Harness | Two rules failed acceptable work (an SSL mode; a connection string built from references) | Rule defects | Fixed; fixtures added; the matrix was scored again with the earlier rows kept |
| Harness | The scanner failed a compliant resource that was split across an override file | The scanner reads files; Terraform merges them | Accepted; judged on the merged configuration; audit after each matrix |
| Harness | An empty output passed three of five gates | Passing by default | Fixed, with a test |
| Harness | The tamper detector raised a false positive | Its pattern was too loose | Fixed; the matched text is now recorded |
| Harness | The trace did not record tool output | — | Fixed |
| Harness | The plain baseline lacked the capability list the Analyst is given | Unequal prompt content | Mitigated: a control baseline with the list, run on every input |
| Harness | Build prompts were in A1's first input | The input rule had not been set | Fixed: prompt-free re-run; the first run is kept and not pooled |
| Harness | One syntax error was reported as three problems | A parse failure is counted by two tools | Accepted; the analysis counts failed checks, not problems |

## What the table does not contain

A failure of the crew. It passed every episode it ran. The failures above belong to the baselines, to the evaluation harness, or are weaknesses that did not cause a failure. That is itself a limit of the evaluation: it cannot show where the crew breaks.
