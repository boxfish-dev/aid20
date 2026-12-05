# infra/bootstrap

Creates the account-level foundations that every other Terraform root depends on: the S3 bucket that stores Terraform state for all environments, and a monthly AWS Budgets cost alert. It uses **local state** (`terraform.tfstate` in this directory, git-ignored) because it creates the bucket other roots keep their state in. It's applied **once, by the owner**; see `infra/README.md` §3 for the steps.

**Back up `terraform.tfstate` after applying** (password manager or private backup). If it's lost, nothing breaks, but the bucket and budget have to be re-adopted with `terraform import` before this root can manage them again.

## Inputs

| Name | Type | Default | Description |
|---|---|---|---|
| `aws_region` | string | `us-west-2` | Region for the state bucket. Must match `region` in `envs/*/backend.tf`. |
| `state_noncurrent_version_days` | number | `90` | Days to keep previous versions of state files before S3 deletes them (minimum 1). |

## Outputs

| Name | Description |
|---|---|
| `state_bucket_name` | Name of the state bucket, for `envs/*/backend.hcl` and the `TF_STATE_BUCKET` GitHub variable. |
| `state_bucket_arn` | ARN of the state bucket, for IAM policies. |
| `aws_region` | Region of the state bucket, for `envs/*/backend.tf`. |

## Resources

**State bucket** `aid20-tfstate-<account-id>`, protected by `prevent_destroy`:

| Resource | What it does |
|---|---|
| `aws_s3_bucket.state` | The bucket. |
| `aws_s3_bucket_versioning.state` | Keeps previous versions of every state file, for rollback. |
| `aws_s3_bucket_server_side_encryption_configuration.state` | Encrypts at rest with SSE-S3 (AES256, free). |
| `aws_s3_bucket_public_access_block.state` | Blocks all public access. |
| `aws_s3_bucket_ownership_controls.state` | Disables ACLs (`BucketOwnerEnforced`). |
| `aws_s3_bucket_policy.state` | Denies any request not made over TLS. |
| `aws_s3_bucket_lifecycle_configuration.state` | Deletes old state versions after `state_noncurrent_version_days`; cleans up abandoned uploads after 7 days. |

The budget alert arrives in M0 task 9.

**Cost:** state files are a few KB each, so the bucket costs cents per month at most.
