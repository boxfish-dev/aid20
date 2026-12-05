# The `terraform` block configures Terraform itself (not AWS).
#
# - required_version: which Terraform CLI versions may run this code. ">= 1.10" because
#   envs/dev relies on native S3 state locking, added in 1.10. The exact version we use is
#   pinned in infra/.terraform-version.
# - required_providers: the plugins this code needs. A *provider* is the plugin that knows
#   how to talk to an API (here: AWS) and defines resource types like aws_s3_bucket.
#   "~> 6.27" means ">= 6.27, < 7.0": any 6.x from 6.27 on (6.27 added S3 Vectors support
#   for Bedrock Knowledge Bases, needed in M3), but never a breaking 7.0.
#
# Lock file: `terraform init` records the exact provider version it picked, with checksums,
# in .terraform.lock.hcl. That file is committed, so every machine and CI use the identical
# provider build. Upgrading is a deliberate `terraform init -upgrade` + commit.
#
# State: this root has NO `backend` block, so Terraform keeps its state (its record of what
# it created) in a LOCAL file, bootstrap/terraform.tfstate. That's deliberate: this root
# creates the S3 bucket that every other root stores its state in, so its own state can't
# live there (the bucket doesn't exist yet when it first runs). The file is git-ignored;
# keep a backup of it somewhere safe after applying (see README.md).
terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.27"
    }
  }
}
