# -----------------------------------------------------------------------------
# SSM Private Hosted Zones (ssm, ssmmessages, ec2messages)
# -----------------------------------------------------------------------------
resource "aws_route53_zone" "sin_ssm" {
  provider = aws.sin
  for_each = toset(local.ssm_services)

  name    = "${each.key}.ap-southeast-1.amazonaws.com"
  comment = "Private DNS for Singapore ${each.key} interface endpoint"

  vpc {
    vpc_id = module.sin_vpcs["hub"].vpc_id
  }

  lifecycle {
    ignore_changes = [vpc]
  }

  tags = {
    Name = "sin-phz-${each.key}"
  }
}

resource "aws_route53_record" "sin_ssm" {
  provider = aws.sin
  for_each = toset(local.ssm_services)

  zone_id = aws_route53_zone.sin_ssm[each.key].zone_id
  name    = aws_route53_zone.sin_ssm[each.key].name
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.sin_ssm[each.key].dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.sin_ssm[each.key].dns_entry[0].hosted_zone_id
    evaluate_target_health = false
  }
}


locals {
  sin_ssm_zone_spoke_pairs = {
    for pair in setproduct(local.ssm_services, local.sin_spokes) :
    "${pair[0]}-${pair[1]}" => {
      service = pair[0]
      spoke   = pair[1]
    }
  }
}

resource "aws_route53_zone_association" "sin_ssm_spokes" {
  provider = aws.sin
  for_each = local.sin_ssm_zone_spoke_pairs

  zone_id = aws_route53_zone.sin_ssm[each.value.service].zone_id
  vpc_id  = module.sin_vpcs[each.value.spoke].vpc_id
}

# -----------------------------------------------------------------------------
# Centralized S3 Private Hosted Zone (Singapore)
# -----------------------------------------------------------------------------
resource "aws_route53_zone" "sin_s3" {
  provider = aws.sin

  name    = "s3.ap-southeast-1.amazonaws.com"
  comment = "Centralized S3 Private DNS for all regions"

  vpc {
    vpc_id = module.sin_vpcs["hub"].vpc_id
  }

  lifecycle {
    ignore_changes = [vpc]
  }

  tags = {
    Name = "sin-phz-s3"
  }
}

resource "aws_route53_record" "sin_s3_apex" {
  provider = aws.sin

  zone_id = aws_route53_zone.sin_s3.zone_id
  name    = "s3.ap-southeast-1.amazonaws.com"
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.sin_s3.dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.sin_s3.dns_entry[0].hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "sin_s3_wildcard" {
  provider = aws.sin

  zone_id = aws_route53_zone.sin_s3.zone_id
  name    = "*.s3.ap-southeast-1.amazonaws.com"
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.sin_s3.dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.sin_s3.dns_entry[0].hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_zone_association" "sin_s3_sin_spokes" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  zone_id = aws_route53_zone.sin_s3.zone_id
  vpc_id  = module.sin_vpcs[each.key].vpc_id
}
