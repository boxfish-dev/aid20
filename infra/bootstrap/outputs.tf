# An `output` publishes a value after apply: `terraform output` prints them, and you'll copy
# them into envs/dev's backend config. (For a module, outputs are also how the calling root
# reads values from it.) Every output has a description.

output "aws_region" {
  description = "Region the state bucket lives in. Use it as `region` in envs/*/backend.tf."
  value       = var.aws_region
}
