resource "aws_route53_zone" "ie_ssm" {
  provider = aws.ie
  for_each = toset(local.ssm_services)

  name    = "${each.key}.eu-west-1.amazonaws.com"
  comment = "Private DNS for Ireland ${each.key} interface endpoint"

  vpc {
    vpc_id     = module.ie_vpcs["hub"].vpc_id
    vpc_region = "eu-west-1"
  }

  lifecycle {
    ignore_changes = [vpc]
  }

  tags = {
    Name = "ie-phz-${each.key}"
  }
}

resource "aws_route53_record" "ie_ssm" {
  provider = aws.ie
  for_each = toset(local.ssm_services)

  zone_id = aws_route53_zone.ie_ssm[each.key].zone_id
  name    = aws_route53_zone.ie_ssm[each.key].name
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.ie_ssm[each.key].dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.ie_ssm[each.key].dns_entry[0].hosted_zone_id
    evaluate_target_health = false
  }
}

locals {
  ie_ssm_zone_spoke_pairs = {
    for pair in setproduct(local.ssm_services, local.ie_spokes) :
    "${pair[0]}-${pair[1]}" => {
      service = pair[0]
      spoke   = pair[1]
    }
  }
}

resource "aws_route53_zone_association" "ie_ssm_spokes" {
  provider = aws.ie
  for_each = local.ie_ssm_zone_spoke_pairs

  zone_id    = aws_route53_zone.ie_ssm[each.value.service].zone_id
  vpc_id     = module.ie_vpcs[each.value.spoke].vpc_id
  vpc_region = "eu-west-1"
}

# --- Cross-region S3 PHZ Association (Singapore S3 PHZ -> Ireland Spokes) ---
resource "aws_route53_zone_association" "sin_s3_ie_spokes" {
  provider = aws.sin
  for_each = toset(local.ie_spokes)

  zone_id    = aws_route53_zone.sin_s3.zone_id
  vpc_id     = module.ie_vpcs[each.key].vpc_id
  vpc_region = "eu-west-1"
}
