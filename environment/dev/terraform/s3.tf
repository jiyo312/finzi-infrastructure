# The bucket that holds the uploaded receipt files. Its name comes from Parameter Store
# (/finzi/dev/S3_BUCKET, see data.aws_ssm_parameter.s3-bucket in iam.tf), the same value the
# API reads as S3_BUCKET, so the name is stored once.
resource "aws_s3_bucket" "finzi" {
  bucket = data.aws_ssm_parameter.s3-bucket.value

  # Terraform refuses to delete the bucket while it still holds files
  force_destroy = false
}

# The receipts are private; nothing should ever be public
resource "aws_s3_bucket_public_access_block" "finzi" {
  bucket = aws_s3_bucket.finzi.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# The API uploads with ServerSideEncryption=AES256; this makes it the default for any
# other upload too
resource "aws_s3_bucket_server_side_encryption_configuration" "finzi" {
  bucket = aws_s3_bucket.finzi.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
