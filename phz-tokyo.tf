resource "aws_route53_zone" "jp_ssm" {
  provider = aws.jp
  for_each = toset(local.ssm_services)

  name    = "${each.key}.ap-northeast-1.amazonaws.com"
  comment = "Private DNS for Tokyo ${each.key} interface endpoint"

  vpc {
    vpc_id     = module.jp_vpcs["hub"].vpc_id
    vpc_region = "ap-northeast-1"
  }

  lifecycle {
    ignore_changes = [vpc]
  }

  tags = {
    Name = "jp-phz-${each.key}"
  }
}

resource "aws_route53_record" "jp_ssm" {
  provider = aws.jp
  for_each = toset(local.ssm_services)

  zone_id = aws_route53_zone.jp_ssm[each.key].zone_id
  name    = aws_route53_zone.jp_ssm[each.key].name
  type    = "A"

  alias {
    name                   = aws_vpc_endpoint.jp_ssm[each.key].dns_entry[0].dns_name
    zone_id                = aws_vpc_endpoint.jp_ssm[each.key].dns_entry[0].hosted_zone_id
    evaluate_target_health = false
  }
}

locals {
  jp_ssm_zone_spoke_pairs = {
    for pair in setproduct(local.ssm_services, local.jp_spokes) :
    "${pair[0]}-${pair[1]}" => {
      service = pair[0]
      spoke   = pair[1]
    }
  }
}

resource "aws_route53_zone_association" "jp_ssm_spokes" {
  provider = aws.jp
  for_each = local.jp_ssm_zone_spoke_pairs

  zone_id    = aws_route53_zone.jp_ssm[each.value.service].zone_id
  vpc_id     = module.jp_vpcs[each.value.spoke].vpc_id
  vpc_region = "ap-northeast-1"
}

# --- Cross-region S3 PHZ Association (Singapore S3 PHZ -> Tokyo Spokes) ---
resource "aws_route53_zone_association" "sin_s3_jp_spokes" {
  provider = aws.sin
  for_each = toset(local.jp_spokes)

  zone_id    = aws_route53_zone.sin_s3.zone_id
  vpc_id     = module.jp_vpcs[each.key].vpc_id
  vpc_region = "ap-northeast-1"
}
