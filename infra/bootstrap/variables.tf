# A `variable` is an input to this root module, referenced as var.<name>. Every variable has
# a type (checked by Terraform) and a description (shown by `terraform plan` prompts and docs).
#
# Values come from, in increasing priority: the `default` below, a terraform.tfvars file in
# this directory (loaded automatically; git-ignored because it can hold personal values such
# as an email address; copy terraform.tfvars.example to start), and `-var name=value` on the
# command line. A variable with no default must be given a value, or plan/apply will ask.

variable "aws_region" {
  description = "AWS region for the state bucket. Must match the `region` in envs/*/backend.tf."
  type        = string
  default     = "us-west-2"
}

variable "state_noncurrent_version_days" {
  description = "Days to keep previous versions of state files after they're replaced, before S3 deletes them."
  type        = number
  default     = 90

  # A `validation` block rejects bad values at plan time with a readable message.
  validation {
    condition     = var.state_noncurrent_version_days >= 1
    error_message = "state_noncurrent_version_days must be at least 1."
  }
}
