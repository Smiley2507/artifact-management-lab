output "state_bucket" {
  description = "S3 bucket to use as the backend for the pipeline and dr stacks."
  value       = aws_s3_bucket.state.bucket
}
