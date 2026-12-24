resource "aws_s3_bucket" "saas_uploads" {
  bucket = var.bucket_name

  tags = {
    Project    = "cap03-saas-python-s3-platform"
    ManagedBy  = "terraform"
    Owner      = "srinutechguru"
  }
}

resource "aws_s3_bucket_public_access_block" "saas_uploads" {
  bucket                  = aws_s3_bucket.saas_uploads.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "saas_uploads" {
  bucket = aws_s3_bucket.saas_uploads.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "saas_uploads" {
  bucket = aws_s3_bucket.saas_uploads.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_iam_policy" "cap03_s3_rw" {
  name        = "${var.bucket_name}-rw-policy"
  description = "Least-privilege S3 policy for SrinuTechGuru Cap03"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = [aws_s3_bucket.saas_uploads.arn]
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = ["${aws_s3_bucket.saas_uploads.arn}/*"]
      }
    ]
  })
}

resource "aws_iam_role" "cap03_irsa" {
  name = "${var.bucket_name}-irsa-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = var.eks_oidc_provider_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${replace(var.eks_oidc_provider_url, "https://", "")}:sub" = "system:serviceaccount:cap03-prod:cap03-s3-sa"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "attach_s3" {
  role       = aws_iam_role.cap03_irsa.name
  policy_arn = aws_iam_policy.cap03_s3_rw.arn
}
