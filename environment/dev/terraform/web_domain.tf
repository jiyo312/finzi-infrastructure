# Custom name for the web app: finzi.jiyopagtananan.com points at the CloudFront distribution.
# The DNS zone is at Hostinger, so the certificate is validated with a record created there.
locals {
  web_domain = "finzi.jiyopagtananan.com"
  dns_zone   = "jiyopagtananan.com"
}

# CloudFront only accepts certificates from us-east-1, whatever region the rest runs in
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

resource "aws_acm_certificate" "web" {
  provider          = aws.us_east_1
  domain_name       = local.web_domain
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

# The CNAME record ACM asks for, as a name relative to the zone (Hostinger adds the zone itself)
resource "hostinger_dns_record" "web_certificate_validation" {
  for_each = {
    for option in aws_acm_certificate.web.domain_validation_options : option.domain_name => option
  }

  zone  = local.dns_zone
  name  = trimsuffix(each.value.resource_record_name, ".${local.dns_zone}.")
  type  = "CNAME"
  value = each.value.resource_record_value
  ttl   = 300
}

# Waits until ACM has seen the record and issued the certificate
resource "aws_acm_certificate_validation" "web" {
  provider                = aws.us_east_1
  certificate_arn         = aws_acm_certificate.web.arn
  validation_record_fqdns = [for option in aws_acm_certificate.web.domain_validation_options : option.resource_record_name]

  depends_on = [hostinger_dns_record.web_certificate_validation]
}

# finzi.jiyopagtananan.com -> the CloudFront distribution domain
resource "hostinger_dns_record" "web" {
  zone  = local.dns_zone
  name  = "finzi"
  type  = "CNAME"
  value = aws_cloudfront_distribution.web.domain_name
  ttl   = 300
}
