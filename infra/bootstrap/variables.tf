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
