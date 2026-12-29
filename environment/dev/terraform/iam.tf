# IAM role for the FastAPI instance. The containers on the instance use it through the
# instance metadata service, so no access keys are stored on the instance or in the env file.

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

# The app's bucket name is stored once, in Parameter Store, where the API also reads it
# (ENVIRONMENT=dev loads /finzi/dev/*). Plan fails early if the parameter doesn't exist.
data "aws_ssm_parameter" "s3-bucket" {
  name = "/finzi/dev/S3_BUCKET"
}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.region
  bucket     = data.aws_ssm_parameter.s3-bucket.value
}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "fastapi" {
  name               = "finzi-fastapi-dev"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

data "aws_iam_policy_document" "fastapi" {
  # head_bucket and the prefix delete in the API need ListBucket on the bucket itself
  statement {
    sid       = "S3Bucket"
    actions   = ["s3:ListBucket", "s3:GetBucketLocation"]
    resources = ["arn:aws:s3:::${local.bucket}"]
  }

  statement {
    sid       = "S3Objects"
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["arn:aws:s3:::${local.bucket}/*"]
  }

  # The API loads its settings from /finzi/dev/* at startup. GetParametersByPath is checked
  # against the path itself as well as the parameters below it.
  statement {
    sid     = "ParameterStore"
    actions = ["ssm:GetParametersByPath", "ssm:GetParameters", "ssm:GetParameter"]
    resources = [
      "arn:aws:ssm:${local.region}:${local.account_id}:parameter/finzi/dev",
      "arn:aws:ssm:${local.region}:${local.account_id}:parameter/finzi/dev/*",
    ]
  }

  # The JSON secret finzi/dev/secrets (no leading slash). Secrets Manager appends a 6 character suffix to the ARN.
  statement {
    sid       = "SecretsManager"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["arn:aws:secretsmanager:${local.region}:${local.account_id}:secret:finzi/dev/secrets-??????"]
  }

  # Read-only, to look up the database endpoint. Connecting to the database is a network
  # and password matter (security group and the POSTGRES_* settings), not an IAM one.
  statement {
    sid       = "RdsDescribe"
    actions   = ["rds:DescribeDBInstances", "rds:DescribeDBClusters"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "fastapi" {
  name   = "finzi-fastapi-dev"
  role   = aws_iam_role.fastapi.id
  policy = data.aws_iam_policy_document.fastapi.json
}

resource "aws_iam_instance_profile" "fastapi" {
  name = "finzi-fastapi-dev"
  role = aws_iam_role.fastapi.name
}
