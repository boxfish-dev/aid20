# A `provider` block configures a provider plugin. Credentials are NOT set here: the AWS
# provider reads them the same way the AWS CLI does, so `export AWS_PROFILE=aid20` before
# running Terraform (see infra/README.md). Never put keys or account IDs in .tf files.
provider "aws" {
  region = var.aws_region

  # default_tags are added to every taggable resource this provider creates, so no resource
  # needs its own tags block for these. They make cost reports and the console filterable by
  # project, and mark resources as Terraform-managed (so nobody edits them by hand).
  # env = "shared" because bootstrap serves every environment, not just dev.
  default_tags {
    tags = {
      project    = "aid20"
      env        = "shared"
      managed-by = "terraform"
    }
  }
}

# A `data` source READS something that already exists, instead of creating it. This one asks
# AWS "who am I?" using the current credentials. It's how we get the account ID (for the
# globally unique state bucket name in the next task) without hard-coding it in the repo.
# Reference it as data.aws_caller_identity.current.account_id.
data "aws_caller_identity" "current" {}
