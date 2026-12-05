# AGENTS.md: infra/

Rules for working on Terraform in this repo, in addition to the root `AGENTS.md`.

## The owner is learning Terraform
- On the **first use of each resource type or concept** (backend, provider, module, variable, output, data source, `for_each`, IAM policy document…), add a short comment explaining what it does and why it's here. Explain the concept, not just the line.
- Prefer explicit, readable configuration over clever constructs. Avoid `dynamic` blocks and deep `for_each` nesting unless clearly needed.
- **No third-party registry modules during M0–M3.** Write resources directly so the owner learns what's underneath. Official provider resources only.
- In PR descriptions for infra changes, include a "What this provisions" section in plain language and any cost implications.

## Safety
- **Never run `terraform apply` or `terraform destroy`.** You may run `fmt`, `validate`, `init -backend=false`, and `plan` if credentials are available. The owner applies.
- Never commit state, `.tfvars` with real values, or credentials. Provide `*.tfvars.example`.
- IAM: least privilege. Scope policies to specific ARNs. No `*` actions on `*` resources. The CI role is read-only plus state access.
- Anything with a recurring cost must be called out in the PR description.

## Conventions
- Files per module: `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf` (and `README.md` with inputs/outputs and a one-paragraph purpose).
- Every variable has a `description` and a `type`. Every output has a `description`.
- Names follow `aid20-<env>-<thing>`. Tags come from provider `default_tags`.
- Pin `required_version` and provider versions in `versions.tf`. Commit `.terraform.lock.hcl`.
- Run `terraform fmt -recursive` before finishing.
