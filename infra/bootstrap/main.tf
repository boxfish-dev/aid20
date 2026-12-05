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

# ---------------------------------------------------------------------------------------------
# Terraform state bucket
#
# A `resource` block declares something Terraform creates and manages: `resource "<type>"
# "<local name>"`. The local name ("state") is only how this code refers to it; the real AWS
# name is the `bucket` argument. Resources refer to each other as <type>.<name>.<attribute>
# (e.g. aws_s3_bucket.state.id). Those references also tell Terraform the ORDER to create
# things in: the settings below all reference the bucket, so the bucket is created first.
#
# Since AWS provider v4, each S3 bucket setting is its own resource (versioning, encryption,
# policy, …) rather than a block inside aws_s3_bucket. More files of code, but each concern
# can be read, changed and planned on its own.
# ---------------------------------------------------------------------------------------------

resource "aws_s3_bucket" "state" {
  # S3 bucket names are global across ALL AWS accounts, so the account ID makes it unique.
  # This bucket serves every environment, so it doesn't follow aid20-<env>-<thing>.
  bucket = "aid20-tfstate-${data.aws_caller_identity.current.account_id}"

  # `lifecycle` changes how Terraform treats the resource. prevent_destroy makes any plan
  # that would delete this bucket FAIL with an error, including `terraform destroy` and
  # changes that force a replacement (e.g. renaming). Losing this bucket loses the record
  # of every other environment's infrastructure. To really delete it, remove this line first,
  # in a reviewed change.
  lifecycle {
    prevent_destroy = true
  }
}

# Versioning keeps every previous version of each object. Every apply overwrites the state
# file; with versioning, a corrupted or mistaken state can be rolled back to an earlier copy.
resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt objects at rest by default. State files can contain sensitive values (resource
# attributes, sometimes secrets). AES256 = SSE-S3: AWS-managed keys, free. SSE-KMS would add
# per-request key charges and buys nothing for a single-owner POC.
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Block every form of public access (public ACLs and public bucket policies), even if a
# later change tried to add one. State must never be public.
resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Disable ACLs entirely: the bucket owner (this account) owns every object, and access is
# controlled only by IAM and the bucket policy. This is AWS's recommended setting.
resource "aws_s3_bucket_ownership_controls" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# `aws_iam_policy_document` is a DATA source that builds IAM policy JSON from HCL blocks.
# Terraform checks the structure and formats the JSON, which is easier to read and review
# than a hand-written JSON string. It creates nothing in AWS; `.json` is the result.
#
# This policy DENIES every S3 action on the bucket and its objects when the request isn't
# made over TLS (aws:SecureTransport = false). An explicit Deny beats any Allow, so even a
# fully privileged user can't read or write state over plain HTTP.
data "aws_iam_policy_document" "state_bucket" {
  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]

    resources = [
      aws_s3_bucket.state.arn,
      "${aws_s3_bucket.state.arn}/*",
    ]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "state" {
  bucket = aws_s3_bucket.state.id
  policy = data.aws_iam_policy_document.state_bucket.json

  # The public access block must exist first: AWS evaluates new bucket policies against it.
  # depends_on adds an ordering that Terraform can't infer from references.
  depends_on = [aws_s3_bucket_public_access_block.state]
}

# Housekeeping so old state versions don't pile up forever (R7.5).
resource "aws_s3_bucket_lifecycle_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    id     = "expire-old-state-versions"
    status = "Enabled"

    # An empty filter means "apply to every object in the bucket".
    filter {}

    # Delete previous (non-current) versions this many days after they were replaced.
    # The current state file is never touched.
    noncurrent_version_expiration {
      noncurrent_days = var.state_noncurrent_version_days
    }

    # Clean up the pieces of large uploads that were interrupted.
    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  # Lifecycle rules for non-current versions need versioning switched on first.
  depends_on = [aws_s3_bucket_versioning.state]
}

# ---------------------------------------------------------------------------------------------
# Cost alert
#
# An AWS Budgets budget tracks the whole account's spend for the month and emails when it
# crosses a threshold. It's an ALERT, not a cap: AWS never stops resources because of it.
# The first two budgets in an account are free.
# ---------------------------------------------------------------------------------------------

resource "aws_budgets_budget" "monthly_cost" {
  name         = "aid20-monthly-cost"
  budget_type  = "COST"
  time_unit    = "MONTHLY"
  limit_amount = tostring(var.monthly_budget_usd) # the API takes the amount as a string
  limit_unit   = "USD"

  # A `notification` block may appear several times; each one is a separate alert.

  # 1. Money actually spent this month has passed N % of the budget.
  notification {
    notification_type          = "ACTUAL"
    comparison_operator        = "GREATER_THAN"
    threshold                  = var.budget_alert_threshold_percent
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.budget_alert_email]
  }

  # 2. AWS's forecast for the month's total is over the full budget. This usually fires
  #    days earlier than the actual-spend alert, while there's still time to react.
  notification {
    notification_type          = "FORECASTED"
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    subscriber_email_addresses = [var.budget_alert_email]
  }
}
