terraform {
  required_providers {
    hostinger = {
      source  = "hostinger/hostinger"
      version = "0.1.23"
    }
  }
}

# The same JSON secret the API reads (see environment.py). Plan fails early if the secret or
# its HOSTINGER_API_TOKEN key doesn't exist.
data "aws_secretsmanager_secret_version" "secrets" {
  secret_id = "finzi/dev/secrets"
}

provider "hostinger" {
  api_token = jsondecode(data.aws_secretsmanager_secret_version.secrets.secret_string)["HOSTINGER_API_TOKEN"]
}

resource "hostinger_dns_record" "subdomains" {
  for_each = {
    api     = aws_eip.fastapi.public_ip
  }

  zone  = "jiyopagtananan.com"
  name  = each.key
  type  = "A"
  value = each.value
  ttl   = 300
}