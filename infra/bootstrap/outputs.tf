# An `output` publishes a value after apply: `terraform output` prints them, and you'll copy
# them into envs/dev's backend config. (For a module, outputs are also how the calling root
# reads values from it.) Every output has a description.

output "state_bucket_name" {
  description = "Name of the Terraform state bucket. Use it as `bucket` in envs/*/backend.hcl and as the TF_STATE_BUCKET GitHub variable."
  value       = aws_s3_bucket.state.bucket
}

output "state_bucket_arn" {
  description = "ARN of the Terraform state bucket (used when writing IAM policies for it)."
  value       = aws_s3_bucket.state.arn
}

output "aws_region" {
  description = "Region the state bucket lives in. Use it as `region` in envs/*/backend.tf."
  value       = var.aws_region
}
