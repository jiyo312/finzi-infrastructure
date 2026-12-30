resource "aws_instance" "fastapi" {
  ami = "ami-05266976ec8b353b8"
  instance_type = "t2.small"
  key_name = data.aws_key_pair.fastapi.key_name
  vpc_security_group_ids = [aws_security_group.fastapi.id]
  user_data = file("${path.module}/user_data.sh")
  user_data_replace_on_change = true
  iam_instance_profile = aws_iam_instance_profile.fastapi.name

  # The API reads POSTGRES_HOST from this parameter at startup, so it must hold the database
  # address before this instance boots
  depends_on = [aws_ssm_parameter.postgres_host]

  # Hop limit 2 lets containers reach the instance metadata service (the role credentials);
  # the default of 1 drops the response at Docker's network bridge.
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }
}

# A fixed public address for the API. Without it, the instance gets a new public IP whenever
# it is replaced (every change to user_data does that) or stopped and started, and the DNS
# record would point at an address that no longer belongs to it.
resource "aws_eip" "fastapi" {
  domain   = "vpc"
  instance = aws_instance.fastapi.id

  tags = {
    Name = "finzi-fastapi-dev"
  }
}

data "aws_key_pair" "fastapi" {
  key_name = "fastapi_key_pair"
}

data "aws_ssm_parameter" "client-ip-address" {
  name = "/finzi/dev/client-ip-address"
}

data "aws_ssm_parameter" "dev-ip-address" {
  name = "/finzi/dev/dev-ip-address"
}

resource "aws_security_group" "fastapi" {
  name = "fastapi-sg"

  # Caddy ends HTTPS here and forwards to the API on the instance. Port 8000 is no longer open:
  # the API listens on the instance's loopback address only.
  # Port 80 is also what Let's Encrypt connects to when it checks that the domain is ours, so
  # both ports must be open to the internet.
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port = 22
    to_port   = 22
    protocol  = "tcp"
    cidr_blocks = [data.aws_ssm_parameter.dev-ip-address.value]
  }


  egress {
    from_port = 0
    to_port   = 0
    protocol  = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}