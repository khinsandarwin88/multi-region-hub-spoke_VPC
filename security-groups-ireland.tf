# =============================================================================
# security-groups-ireland.tf
# Ireland Least-privilege Security Groups
# =============================================================================

resource "aws_security_group" "ie_spoke_ec2" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  name        = "ie-${each.key}-ec2-sg"
  description = "Private EC2 in ie-${each.key}: HTTPS to Ireland SSM and Singapore S3 endpoints"
  vpc_id      = module.ie_vpcs[each.key].vpc_id

  tags = {
    Name = "ie-${each.key}-ec2-sg"
  }
}

resource "aws_vpc_security_group_egress_rule" "ie_spoke_to_ie_ssm" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  security_group_id            = aws_security_group.ie_spoke_ec2[each.key].id
  referenced_security_group_id = aws_security_group.ie_hub_ssm_endpoint.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS outbound to Ireland Hub SSM endpoints"

  depends_on = [aws_vpc_peering_connection.ie_spoke_to_ie_hub]
}

locals {
  ie_spoke_sin_subnet_pairs = {
    for pair in setproduct(local.ie_spokes, keys(module.sin_vpcs["hub"].subnet_cidrs)) :
    "${pair[0]}-${pair[1]}" => {
      spoke = pair[0]
      cidr  = module.sin_vpcs["hub"].subnet_cidrs[pair[1]]
    }
  }
}

resource "aws_vpc_security_group_egress_rule" "ie_spoke_to_sin_s3" {
  provider = aws.ie
  for_each = local.ie_spoke_sin_subnet_pairs

  security_group_id = aws_security_group.ie_spoke_ec2[each.value.spoke].id
  cidr_ipv4         = each.value.cidr
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS outbound to Singapore Hub subnets for centralized S3 endpoint"
}

# --- Ireland Hub SSM Endpoint SG ---
resource "aws_security_group" "ie_hub_ssm_endpoint" {
  provider = aws.ie

  name        = "ie-hub-ssm-endpoint-sg"
  description = "Allow HTTPS inbound from Ireland spokes to SSM endpoints"
  vpc_id      = module.ie_vpcs["hub"].vpc_id

  tags = {
    Name = "ie-hub-ssm-endpoint-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "ie_hub_ssm_from_spokes" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  security_group_id            = aws_security_group.ie_hub_ssm_endpoint.id
  referenced_security_group_id = aws_security_group.ie_spoke_ec2[each.key].id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS inbound from ie-${each.key} EC2 SG"

  depends_on = [aws_vpc_peering_connection.ie_spoke_to_ie_hub]
}

resource "aws_vpc_security_group_ingress_rule" "sin_hub_s3_from_ie_spokes" {
  provider = aws.sin
  for_each = toset(local.ie_spokes)

  security_group_id = aws_security_group.sin_hub_s3_endpoint.id
  cidr_ipv4         = module.ie_vpcs[each.key].cidr_block
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS inbound from ie-${each.key} CIDR for centralized S3"
}
