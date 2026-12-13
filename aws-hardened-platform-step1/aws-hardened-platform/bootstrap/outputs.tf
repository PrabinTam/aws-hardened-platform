output "state_bucket" {
  description = "Put this in terraform/envs/dev/backend.tf"
  value       = aws_s3_bucket.tfstate.bucket
}

output "github_actions_role_arn" {
  description = "Save as the AWS_ROLE_ARN variable in the GitHub repository"
  value       = aws_iam_role.github_actions.arn
}
