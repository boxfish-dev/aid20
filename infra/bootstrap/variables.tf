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

variable "monthly_budget_usd" {
  description = "Monthly AWS cost budget in USD for the whole account. Alerts only; nothing is stopped."
  type        = number
  default     = 10

  validation {
    condition     = var.monthly_budget_usd > 0
    error_message = "monthly_budget_usd must be greater than 0."
  }
}

variable "budget_alert_threshold_percent" {
  description = "Email when ACTUAL spend this month passes this percentage of the budget."
  type        = number
  default     = 80

  validation {
    condition     = var.budget_alert_threshold_percent > 0 && var.budget_alert_threshold_percent <= 100
    error_message = "budget_alert_threshold_percent must be between 1 and 100."
  }
}

# No default: you must set it in terraform.tfvars (git-ignored), so a real address is never
# committed. `sensitive = true` makes Terraform print "(sensitive value)" instead of the
# address in plan/apply output and logs. (It is still stored in plain text in the state file,
# which is one more reason state lives only in the private, encrypted bucket or on your disk.)
variable "budget_alert_email" {
  description = "Email address that receives the budget alerts."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", var.budget_alert_email))
    error_message = "budget_alert_email must look like an email address."
  }
}
