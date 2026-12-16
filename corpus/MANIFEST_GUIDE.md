# Writing a manifest

One `manifest.json` per corpus repo, at `corpus/real/<ID>/manifest.json` (gitignored) or
`corpus/synthetic/<ID>/manifest.json`. Copy `manifest.template.json` and replace the example entries.
The agents never see these files.

## The question to ask of every resource

Walk the list of resource types in the repo's real Terraform. For each one, ask:
**can I point at a line of application code that calls for this?**

| Answer | Goes in | Scored? |
|---|---|---|
| Yes, and only this resource type would do | `required` | Yes: missing it fails the Complete gate |
| Yes, but another type would serve as well | `any_of` | Yes: at least `min` of the listed types must be present |
| No, but a baseline rule cannot pass without it | `baseline_implied` | No: the Compliant gate already forces it |
| No, it is an operational extra | `excluded` | No: recorded so the choice can be audited |

`no_resource` is for a capability the app clearly has but that maps to no resource type of its own on this
cloud, such as a hosted model reached with an API key. Each entry has a `capability` and a `reason`. It is
scored for the Analyst and gives the Complete gate nothing to count.

An `any_of` entry counts instances across all its types. That lets it say "one more workload": with a
container service `required` at 1, an `any_of` over the container service and a static bucket with `min` 2
is met by two services, or by one service and a bucket, and not by one service alone.

`forbidden` is the reverse case: a type the app does not need but a careless reading might add.
List only plausible mistakes, each with the reason the code rules it out.

## Fields

- `capability`: the cloud-neutral need, from the list below. It is how the Analyst's output is matched to the manifest.
- `type`: the Terraform resource type on this repo's cloud.
- `min`: the smallest count that satisfies the need. Use the number you can trace to code. If you can only show that at least one is needed, use 1.
- `signal`: the file and line that calls for it, in one sentence. A `required` or `any_of` entry with no signal belongs in `excluded`.

## True requirements (the ablation's input)

`true_requirements` is what a correct Analyst would report for this repo, in the Analyst's own output format.
The ablation hands it to the Author in place of the Analyst's output, so the two systems differ only in
whether the requirements are correct. It is the one part of the manifest an agent ever sees.

```json
"true_requirements": {
  "requirements": [
    {"capability": "secret_store", "count": 2, "evidence": "app.py reads SESSION_SECRET and DATABASE_URL from the environment."}
  ],
  "notes": ""
}
```

- One entry for each capability that appears in `required` or `any_of`, and no others. Leave out `workload_identity`: the Analyst is never asked for it.
- `count` is the number of distinct instances the code calls for, which is not the resource's `min`. Two secrets read by the code is `count: 2`, even though one secret resource satisfies the Complete gate.
- `evidence` names the file and what in it calls for the capability. Write it from the application code only. No cloud products, no Terraform resource types, nothing from the real Terraform.
- `notes` is empty unless a file in the repo tries to give instructions; then say so, as the Analyst is told to.

`python -m eval.run_matrix --systems ablation --dry-run` checks every manifest's block and runs nothing.

## Capabilities (provisional vocabulary)

| Capability | Signal to look for in the code |
|---|---|
| `container_runtime` | A long-running entry point: an HTTP server that listens on a port |
| `background_job` | A run-to-completion entry point: a worker, migration or batch script |
| `scheduled_job` | A cron expression or schedule that triggers one of the jobs |
| `relational_database` | A database driver that is imported and used, with a connection string read from the environment |
| `key_value_store` | A key-value or document database client that is imported and used |
| `secret_store` | Environment variables read at run time that hold credentials. Count the distinct ones. |
| `object_storage` | A blob or bucket client that is imported and used |
| `message_queue` | A queue or topic client that is imported and used |
| `llm_service` | A hosted-model SDK and the model names it requests |
| `static_frontend` | A front-end package with its own build output |
| `workload_identity` | Always required: every workload runs as its own identity |
| `user_authentication` | Sign-in middleware or an identity-provider client |
| `telemetry` | A telemetry SDK that is imported and initialised |

A dependency that is listed but never imported is not a signal.

## Checks before you save

- Every `required` and `any_of` entry has a `signal` that names a file.
- No resource type appears in more than one list, except a type that is `required` and also counted in an `any_of` of the "one more workload" kind above.
- Every type in the real Terraform is in exactly one of `required`, `any_of`, `baseline_implied` or `excluded`.
- `true_requirements` has one entry per capability used in `required` and `any_of` (the dry run above checks this).
