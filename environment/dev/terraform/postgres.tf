# A separate EC2 instance that runs Postgres in Docker. The data lives on its own EBS
# volume, so replacing the instance does not delete the database.

locals {
  # The volume and the instance must stay in the same Availability Zone, so it is fixed here
  # instead of being picked at random by the default subnet
  postgres_az = "${local.region}a"
}

# Port 5432 is open to the FastAPI instance's security group only, so the database cannot be
# reached from the internet or from anything else in the VPC.
resource "aws_security_group" "postgres" {
  name = "postgres-sg"

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.fastapi.id]
  }

  # Your own machine, for running Liquibase or psql by hand. The traffic is not encrypted,
  # so remove this rule when you no longer need it.
  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [data.aws_ssm_parameter.dev-ip-address.value]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [data.aws_ssm_parameter.dev-ip-address.value]
  }

  # Needed to install packages, pull the Docker image and call AWS
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# The instance's own role: it reads only what it needs to start Postgres
resource "aws_iam_role" "postgres" {
  name               = "finzi-postgres-dev"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

data "aws_iam_policy_document" "postgres" {
  statement {
    sid     = "ParameterStore"
    actions = ["ssm:GetParameter"]
    resources = [
      "arn:aws:ssm:${local.region}:${local.account_id}:parameter/finzi/dev/POSTGRES_USER",
      "arn:aws:ssm:${local.region}:${local.account_id}:parameter/finzi/dev/POSTGRES_DB",
    ]
  }

  # The password is one key inside the JSON secret, but GetSecretValue returns the whole secret
  statement {
    sid       = "SecretsManager"
    actions   = ["secretsmanager:GetSecretValue"]
    resources = ["arn:aws:secretsmanager:${local.region}:${local.account_id}:secret:finzi/dev/secrets-??????"]
  }
}

resource "aws_iam_role_policy" "postgres" {
  name   = "finzi-postgres-dev"
  role   = aws_iam_role.postgres.id
  policy = data.aws_iam_policy_document.postgres.json
}

resource "aws_iam_instance_profile" "postgres" {
  name = "finzi-postgres-dev"
  role = aws_iam_role.postgres.name
}

data "aws_key_pair" "postgres" {
  key_name = "postgres_key_pair"
}

resource "aws_instance" "postgres" {
  ami                    = "ami-05266976ec8b353b8"
  instance_type          = "t3.small"
  availability_zone      = local.postgres_az
  key_name               = data.aws_key_pair.postgres.key_name
  vpc_security_group_ids = [aws_security_group.postgres.id]
  iam_instance_profile   = aws_iam_instance_profile.postgres.name
  user_data              = file("${path.module}/user_data_postgres.sh")

  metadata_options {
    http_tokens = "required"
    # Postgres runs in a container that needs no AWS credentials, so the default of 1 is enough
    http_put_response_hop_limit = 1
  }

  tags = {
    Name = "finzi-postgres-dev"
  }

  lifecycle {
    # The script runs once, on first boot. Without this, editing it would stop and restart
    # the database host for nothing, and unlike the FastAPI instance this one is not
    # replaced when user_data changes.
    ignore_changes = [user_data]
  }
}

resource "aws_ebs_volume" "postgres_data" {
  availability_zone = local.postgres_az
  size              = 20
  type              = "gp3"
  encrypted         = true

  tags = {
    Name = "finzi-postgres-dev-data"
  }
}

resource "aws_volume_attachment" "postgres_data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.postgres_data.id
  instance_id = aws_instance.postgres.id
}

# The API reads POSTGRES_HOST from this parameter when it starts. Terraform writes it from the
# database instance's private IP, and the FastAPI instance depends on it (see fastapi.tf), so
# the parameter holds the right address before the API starts. If the database instance is
# replaced, the next apply updates it; restart the API container to pick it up.
resource "aws_ssm_parameter" "postgres_host" {
  name = "/finzi/dev/POSTGRES_HOST"
  type = "String"
  # insecure_value because an IP address is not a secret, and value would hide it in plans
  insecure_value = aws_instance.postgres.private_ip
  # Take over the parameter if it was created by hand before
  overwrite = true
}

output "postgres_private_ip" {
  value = aws_instance.postgres.private_ip
}
