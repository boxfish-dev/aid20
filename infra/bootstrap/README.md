# infra/bootstrap

Creates the account-level foundations that every other Terraform root depends on: the S3 bucket that stores Terraform state for all environments, and a monthly AWS Budgets cost alert. It uses **local state** (`terraform.tfstate` in this directory, git-ignored) because it creates the bucket other roots keep their state in. It's applied **once, by the owner**; see `infra/README.md` §3 for the steps.

**Back up `terraform.tfstate` after applying** (password manager or private backup). If it's lost, nothing breaks, but the bucket and budget have to be re-adopted with `terraform import` before this root can manage them again.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `aws_region` | string | `us-west-2` | Region for the state bucket. Must match `region` in `envs/*/backend.tf`. |

## Outputs

| Name | Description |
|---|---|
| `aws_region` | Region of the state bucket, for `envs/*/backend.tf`. |

## Resources

None yet. The state bucket arrives in M0 task 8, the budget alert in task 9.
