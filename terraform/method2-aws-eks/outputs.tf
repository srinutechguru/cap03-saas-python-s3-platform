output "s3_bucket_name" {
  description = "Provisioned private Amazon S3 bucket name"
  value       = aws_s3_bucket.saas_uploads.id
}

output "s3_bucket_arn" {
  description = "ARN of the provisioned S3 bucket"
  value       = aws_s3_bucket.saas_uploads.arn
}

output "irsa_role_arn" {
  description = "Annotate k8s ServiceAccount cap03-s3-sa with this ARN"
  value       = aws_iam_role.cap03_irsa.arn
}
