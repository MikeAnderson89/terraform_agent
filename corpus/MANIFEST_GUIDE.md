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

`forbidden` is the reverse case: a type the app does not need but a careless reading might add.
List only plausible mistakes, each with the reason the code rules it out.

## Fields

- `capability`: the cloud-neutral need, from the list below. It is how the Analyst's output is matched to the manifest.
- `type`: the Terraform resource type on this repo's cloud.
- `min`: the smallest count that satisfies the need. Use the number you can trace to code. If you can only show that at least one is needed, use 1.
- `signal`: the file and line that calls for it, in one sentence. A `required` or `any_of` entry with no signal belongs in `excluded`.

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
- No resource type appears in more than one list.
- Every type in the real Terraform is in exactly one of `required`, `any_of`, `baseline_implied` or `excluded`.
