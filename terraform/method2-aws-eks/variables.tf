variable "aws_region" {
  description = "AWS region for the S3 bucket"
  type        = string
  default     = "ap-south-1"
}

variable "bucket_name" {
  description = "Globally unique Amazon S3 bucket name for Cap03 SaaS uploads"
  type        = string
  default     = "srinutechguru-cap03-saas-uploads-prod"
}

variable "eks_oidc_provider_arn" {
  description = "ARN of the EKS cluster OIDC provider for IRSA"
  type        = string
}

variable "eks_oidc_provider_url" {
  description = "Issuer URL of the EKS cluster OIDC provider (including https://)"
  type        = string
}
