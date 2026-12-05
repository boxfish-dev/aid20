# Infrastructure (v0)

AWS, provisioned with Terraform. The owner is **learning Terraform** on this project; see `infra/AGENTS.md` for how agents should work here.

## Basics
- Region: `us-west-2` (configurable variable).
- One environment for the POC: `dev`.
- Naming: `aid20-<env>-<thing>` (e.g. `aid20-dev-rules-source`).
- Default tags on every resource via the provider's `default_tags`: `project = aid20`, `env`, `managed-by = terraform`.
- Terraform ≥ 1.10 (native S3 state locking). AWS provider pinned to a recent 6.x (≥ 6.27 for S3 Vectors Knowledge Base support).

## Layout
```
infra/
  bootstrap/          state bucket + budget alert; LOCAL state; applied once by hand
  modules/
    github-oidc/      OIDC provider + CI plan role (read-only)      [M0]
    rules-kb/         source bucket, S3 Vectors bucket+index, Bedrock KB, data source, IAM  [M3]
    data/             DynamoDB events table, artifacts bucket       [M4]
    api/              Lambda + HTTP API                              [later]
    web/              S3 + CloudFront                                [later]
  envs/
    dev/              root module wiring modules together; S3 backend
```

## State
- Bucket created by `bootstrap/` (versioning on, SSE on, public access blocked).
- `envs/dev` backend: `backend "s3" { bucket, key = "dev/terraform.tfstate", region, use_lockfile = true }`. **No DynamoDB lock table.** DynamoDB locking is deprecated.

## Cost guardrails
- `bootstrap/` creates an AWS Budgets monthly budget with email alerts (amount is a variable; start low).
- Vector store: **S3 Vectors**, not OpenSearch Serverless (which has a significant minimum monthly cost even when idle).
- DynamoDB on-demand billing.
- KB parsing uses a foundation model. Ingest the SRD deliberately (a script, not on every apply).

## CI (GitHub Actions)
- OIDC: GitHub → `aid20-dev-ci-plan` role (read-only + state read/lock). No long-lived AWS keys in GitHub.
- On PRs touching `infra/`: `terraform fmt -check -recursive`, `terraform validate`, `terraform plan` for `envs/dev`, with plan output posted as a PR comment.
- **No `apply` in CI during the POC.** The owner applies locally after reviewing the plan.

## Local
- The owner uses a named AWS CLI profile (`AWS_PROFILE`). Never hard-code credentials or account IDs; use `data "aws_caller_identity"`.
- `.gitignore`: `.terraform/`, `*.tfstate*`, `*.tfvars` (except `*.tfvars.example`), `.terraform.lock.hcl` is **committed**.
