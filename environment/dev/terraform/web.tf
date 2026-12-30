# The bucket that holds the finzi-web build (the contents of dist/ after `npm run build`).
# It is private: nothing in it is public. A CloudFront distribution with an origin access
# control, or another reader, has to be allowed explicitly with a bucket policy.
resource "aws_s3_bucket" "web" {
  # Bucket names are global, so the account id keeps this one unique
  bucket = "finzi-web-dev-${local.account_id}"

  # Terraform refuses to delete the bucket while it still holds files
  force_destroy = false
}

resource "aws_s3_bucket_public_access_block" "web" {
  bucket = aws_s3_bucket.web.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "web" {
  bucket = aws_s3_bucket.web.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# For the deploy step in finzi-web: aws s3 sync dist/ s3://<web_bucket> --delete
output "web_bucket" {
  value = aws_s3_bucket.web.bucket
}
