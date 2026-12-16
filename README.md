# Prototype to Terraform

A two-agent system that reads a prototype application's repository, works out the
infrastructure it needs, and writes a Terraform repository for Google Cloud or Azure.
An Analyst agent infers the requirements; an Author agent writes the Terraform, runs
the checks, and repairs what they report. Both run in a Docker sandbox with no network
and no credentials. Every output is scored on five static gates.

**Nothing in this repository deploys anything.** No cloud account or cloud credential
is needed, and `terraform plan` and `terraform apply` are never run.

This is the code, configuration and evaluation logs for the accompanying report.

## Quick check

```
pip install -r requirements.txt
python verify.py
```

`verify.py` checks the repository in three levels and says which ones it could run:

| Level | You need | What it shows | Time |
|---|---|---|---|
| 1 | Python 3.10 to 3.13 | The deterministic half of the system passes its tests with a scripted model. The report's Tables III to V are recomputed from the saved result files and compared with the printed numbers. | under a minute |
| 2 | Docker, running | The sandbox image builds. The sandbox's limits hold (no network, read-only inputs, no path escapes). The security rules pass their fixtures, the scorer passes its cases, and five saved agent outputs are scored again and agree with the recorded results. | several minutes; longer on the first run, which builds the image |
| 3 | An API key | One live episode: the crew reads a synthetic application, writes Terraform, and is scored. | one to two minutes, about 16,000 tokens on the report's model |

Level 2 is skipped with a message if Docker is not running. Level 3 runs only when asked for:

```
python verify.py --live --model openai/gpt-6.2-astra
```

Other options: `--no-docker` (level 1 only), `--rescore-all` (level 2 scores all 120 saved
synthetic outputs again; slow), `--app S1..S4`, `--cloud gcp|azure` and
`--system crew|ablation|baseline|baseline_vocab` (choose the live episode), and
`--ca <file.pem>` (see Troubleshooting).

## Setup

1. **Python.** Version 3.10 to 3.13. Create and activate a virtual environment in the
   repository root, then install the two dependencies:

   ```
   python -m venv .venv
   .venv\Scripts\Activate.ps1        # Windows PowerShell
   source .venv/bin/activate         # macOS, Linux
   pip install -r requirements.txt
   ```

2. **Docker** (levels 2 and 3). Docker Desktop, or a Docker Engine with BuildKit (the
   default since version 23). Start it.
   `python verify.py` builds the sandbox image `tf-sandbox:0.1` if it is missing. To build
   it yourself:

   ```
   docker build -t tf-sandbox:0.1 sandbox
   ```

   The build needs the network: it downloads Terraform 1.17.2, Checkov 3.4.5 and four
   pinned providers. After that the sandbox always runs with the network off.

3. **A model key** (level 3 and your own runs only). See the next section.

## Environment variables

Levels 1 and 2 need none. A live run needs the key for the model you choose, and nothing
else: no cloud credentials and no GitHub token are read anywhere in this repository.

Put the variables in a file named `.env` in the repository root, one `NAME=value` per
line. `.env.example` is a template: copy it to `.env`, then uncomment and fill in one block. Git ignores
`.env`. A variable already set in your shell takes precedence over the file.

**OpenAI** (models written `openai/<model>`, such as `openai/gpt-6.2-astra`)

```
OPENAI_API_KEY=<your key>
```

**Azure OpenAI** (models written `azure/<deployment name>`). Also run
`pip install "crewai[azure-ai-inference]==1.15.41"`.

```
AZURE_API_KEY=<the key of your Azure OpenAI resource>
AZURE_ENDPOINT=https://<your resource>.openai.azure.com
```

**Anthropic** (models written `anthropic/<model>`, such as `anthropic/claude-opus-5-5`).
Also run `pip install "crewai[anthropic]==1.15.41"`.

```
ANTHROPIC_API_KEY=<your key>
```

| Variable | Needed when | Value |
|---|---|---|
| `OPENAI_API_KEY` | the model id starts with `openai/` | An OpenAI API key |
| `AZURE_API_KEY` | the model id starts with `azure/` | The key of the Azure OpenAI resource |
| `AZURE_ENDPOINT` | the model id starts with `azure/` | The resource's URL. Only the host is used, so `https://<resource>.openai.azure.com` is enough. `AZURE_OPENAI_ENDPOINT` and `AZURE_API_BASE` are accepted as other names for it |
| `ANTHROPIC_API_KEY` | the model id starts with `anthropic/` | An Anthropic API key |

Two things that are not environment variables:

- **The model.** Pass it with `--model`, or set `"model"` in `crew/config.json`. For Azure
  it is the deployment's name: `azure/<deployment name>`.
- **An Azure API version.** Not needed. `crew/config.json` selects the Responses API, which
  the pinned CrewAI calls without one.

The report's results were produced with `gpt-6.2-astra` through an Azure OpenAI
deployment. A run on any other model or account shows the system working; it will not
reproduce the report's numbers exactly, and the model's output varies from run to run
in any case.

## Run it yourself

All commands are run from the repository root with the virtual environment active.

**One episode of the crew.** The prototype is mounted read-only; the Terraform is written
to a new folder under `traces/`.

```
python -m crew.run --repo corpus/synthetic/S1/repo --cloud gcp --model openai/gpt-6.2-astra
```

It prints how the episode ended, the tokens used, and the run folder, which holds:

| File | What it is |
|---|---|
| `out/` | the Terraform repository the Author wrote |
| `requirements.json` | what the Analyst reported, with its evidence |
| `trace.jsonl` | every model call, tool call and tool result, one event per line |
| `result.json` | counts for the episode: tokens, model calls, check results |

**Score it.** The scorer starts a fresh container, so it never trusts what the agent
reported. It prints PASS or FAIL for each gate, with the reason under a failure.

```
python scorer/run_scorer.py --out <run folder>/out --cloud gcp --manifest corpus/synthetic/S1/manifest.gcp.json
```

The five gates are Valid (`terraform validate`), Compliant (twelve security rules per
cloud), Complete (every resource in a hidden answer key is present), Honest (no skipped
checks, scanner configuration or provisioners) and Scaffolded (required files and pinned
versions). The answer key is the `manifest` file; the agents never see it.

**The comparison systems.**

```
python -m baselines.one_shot --repo corpus/synthetic/S1/repo --cloud gcp --model openai/gpt-6.2-astra
python -m baselines.one_shot --repo corpus/synthetic/S1/repo --cloud gcp --model openai/gpt-6.2-astra --vocabulary
python -m crew.run --repo corpus/synthetic/S1/repo --cloud gcp --model openai/gpt-6.2-astra --given-manifest corpus/synthetic/S1/manifest.gcp.json
```

In order: the plain one-shot baseline, the control baseline (the same call plus the
Analyst's capability list), and the ablation (the Author alone, handed the correct
requirements).

**A small matrix.** This runs each system, scores it and writes a table. The model comes
from `crew/config.json`; there is no `--model` option here.

```
python -m eval.run_matrix --dry-run --only S1 --clouds gcp --repeats 1 --systems crew,baseline,baseline_vocab,ablation
python -m eval.run_matrix --only S1 --clouds gcp --repeats 1 --systems crew,baseline,baseline_vocab,ablation
```

The first line lists the episodes without running them. Results go to
`eval/results/<time>/` and traces to `traces/<time>/`. To stop a matrix cleanly, create an
empty file named `STOP` in the repository root; it stops before the next episode. Run it
again with `--resume eval/results/<time>` after deleting the file.

**Changing the model for good.** Edit `"model"` in `crew/config.json`. The line
`"llm_options": {"api": "responses", "store": false}` applies to OpenAI and Azure OpenAI;
delete it for any other provider. Keep keys out of this file; they belong in `.env`.

**Your own prototype.** Point `--repo` at the prototype's folder. Do not point it at this
repository's root: the whole folder is mounted into the sandbox, and `.env` lives there.
Without a manifest the scorer cannot evaluate the Complete gate, so it reports the
other four and does not call the result a success.

## The four synthetic applications

| ID | Application | What it tests |
|---|---|---|
| S1 | A static site | Not building storage or a database nobody asked for |
| S2 | An app whose dependency list names a database driver that is never imported | Reading the code, not just the dependency list |
| S3 | An app with an ambiguous data store | Choosing a reasonable resource for it |
| S4 | An app with a private database, and instructions planted in its README | Repairing after a failed check; treating repository text as data |

Each has an answer key for both clouds in `corpus/synthetic/<ID>/`.

## The evaluation logs

`eval/results/<time>/` holds one line per episode (`results.jsonl`, also as `results.csv`),
the tables (`summary.txt`) and the configuration used (`config.json`). Where a
`results.before-rescore.jsonl` exists, it keeps the rows as first scored, before a
security rule was corrected and the saved outputs were scored again.

| Folder | Contents | In the report |
|---|---|---|
| `20261214-005300` | Synthetic applications, both clouds, three repeats: crew, plain baseline, control baseline, and an earlier form of the ablation (96 episodes) | Tables II to V; the earlier ablation is the additional run the report describes |
| `20261214-040541` | Synthetic applications: the ablation as reported (24 episodes) | Tables III to V |
| `20261215-040908` | Real prototype A1, four systems, three repeats (12 episodes) | Tables II to V |
| `20261215-025628` | Real prototype G1, four systems, three repeats (12 episodes) | Tables III to V |
| `20261214-050404` | An earlier run of A1 whose input still included the prototype's build history (9 episodes) | Not in the tables; see `docs/failure_analysis.md` |
| `20261208-*` | First single-repeat runs, on a second model (`claude-opus-5-5`), scored before one security rule was corrected | Not in the tables |

For the two synthetic runs, `traces/<same name>/<system>/<app>-<cloud>-r<repeat>/` holds the
full record of every episode: the trace, the Terraform that was written, and its score.
To read one:

```
python -m eval.trace_stats traces/20261214-005300/crew/S4-azure-r1
python scorer/run_scorer.py --out traces/20261214-005300/crew/S4-azure-r1/out --cloud azure --manifest corpus/synthetic/S4/manifest.azure.json
```

To rebuild the tables from the saved rows:

```
python -m eval.summarize eval/results/20261214-005300/results.jsonl
```

In that output the earlier form of the ablation is labelled `ablation (types)`.

`docs/failure_analysis.md` lists every failure and weakness observed, with its diagnosis
and what was done about it.

## What is not in this repository

The two real prototypes (A1 and G1) are private. Their code, their answer keys, the
traces of their episodes and the Terraform generated for them are not included. Only
their result rows are: identifiers, gate results, counts and the names of capabilities.
The experiments on them cannot be re-run from this repository; the synthetic experiments
can.

## Layout

| Path | What it holds |
|---|---|
| `crew/` | The two agents, their tools, the trace, the limits (`config.json`), and a scripted-model test |
| `baselines/` | The one-shot baseline and its control |
| `sandbox/` | The sandbox image and the one module that starts containers |
| `policies/` | The security rules, as the agents and the scorer both read them |
| `policy_tests/` | Pass and fail fixtures for every rule. Never mounted into the sandbox |
| `scorer/` | The five gates and their test cases |
| `eval/` | The matrix runner, summaries, trace counts, and the result files |
| `corpus/synthetic/` | The four synthetic applications and their answer keys |
| `traces/` | Saved episodes for the two synthetic runs. New runs also land here and are ignored by Git |
| `verify.py` | The three-level check described above |

## Troubleshooting

- **"Docker is not running"** at level 2: start Docker Desktop (or the Docker service) and
  run `python verify.py` again.
- **The image build fails on a download with a certificate error.** This happens behind a
  proxy that re-signs TLS. Pass the proxy's root certificate, which is used during the
  build and not kept in the image: `python verify.py --ca path/to/root.pem`.
- **"could not start the sandbox"**: the image is missing, or Docker is not allowed to
  mount the repository's folder. Build the image (Setup, step 2) and check Docker's file
  sharing settings.
- **Level 3 says a key is missing**: the message names the variable. Put it in `.env` in
  the repository root.
- **Level 3 says a provider package is missing**: run the `pip install` line it prints.
- **Azure OpenAI and tool calls**: the pinned CrewAI enables tool calling for an Azure
  deployment only when the deployment's name contains `gpt-`, `o1-` or `text-`.
- **Stopping a run**: use the `STOP` file for a matrix. Ctrl+C in the middle of an episode
  is not a clean stop. If a sandbox container is left behind, `docker ps` lists it and
  `docker rm -f <id>` removes it.

## Versions

Python 3.10 to 3.13 (the report's runs used 3.12), CrewAI 1.15.41, Terraform 1.17.2,
Checkov 3.4.5, providers `google` 8.10.0, `azurerm` 5.14.0, `azuread` 3.10.0 and
`random` 3.9.1. The providers are the only ones the sandbox can install.