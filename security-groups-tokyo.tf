# =============================================================================
# security-groups-tokyo.tf
# Tokyo Least-privilege Security Groups
#
# 1) Same-region (jp-spoke <-> jp-hub SSM): use SG referencing
# 2) Cross-region (jp-spoke <-> sin-hub S3): SG referencing isn't supported, so use CIDR
#    - jp-spoke egress: Singapore Hub's S3 subnet CIDRs (10.10.1.0/24, 10.10.2.0/24)
#    - sin-hub S3 SG ingress: Tokyo Spoke CIDRs (10.21.0.0/16, 10.22.0.0/16)
# =============================================================================

resource "aws_security_group" "jp_spoke_ec2" {
  provider = aws.jp
  for_each = toset(local.jp_spokes)

  name        = "jp-${each.key}-ec2-sg"
  description = "Private EC2 in jp-${each.key}: HTTPS to Tokyo SSM and Singapore S3 endpoints"
  vpc_id      = module.jp_vpcs[each.key].vpc_id

  tags = {
    Name = "jp-${each.key}-ec2-sg"
  }
}

resource "aws_vpc_security_group_egress_rule" "jp_spoke_to_jp_ssm" {
  provider = aws.jp
  for_each = toset(local.jp_spokes)

  security_group_id            = aws_security_group.jp_spoke_ec2[each.key].id
  referenced_security_group_id = aws_security_group.jp_hub_ssm_endpoint.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS outbound to Tokyo Hub SSM endpoints"

  depends_on = [aws_vpc_peering_connection.jp_spoke_to_jp_hub]
}

# Cross-region S3 egress (Singapore Hub subnet CIDRs)
locals {
  jp_spoke_sin_subnet_pairs = {
    for pair in setproduct(local.jp_spokes, keys(module.sin_vpcs["hub"].subnet_cidrs)) :
    "${pair[0]}-${pair[1]}" => {
      spoke = pair[0]
      cidr  = module.sin_vpcs["hub"].subnet_cidrs[pair[1]]
    }
  }
}

resource "aws_vpc_security_group_egress_rule" "jp_spoke_to_sin_s3" {
  provider = aws.jp
  for_each = local.jp_spoke_sin_subnet_pairs

  security_group_id = aws_security_group.jp_spoke_ec2[each.value.spoke].id
  cidr_ipv4         = each.value.cidr
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS outbound to Singapore Hub subnets for centralized S3 endpoint"
}

# --- Tokyo Hub SSM Endpoint SG ---
resource "aws_security_group" "jp_hub_ssm_endpoint" {
  provider = aws.jp

  name        = "jp-hub-ssm-endpoint-sg"
  description = "Allow HTTPS inbound from Tokyo spokes to SSM endpoints"
  vpc_id      = module.jp_vpcs["hub"].vpc_id

  tags = {
    Name = "jp-hub-ssm-endpoint-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "jp_hub_ssm_from_spokes" {
  provider = aws.jp
  for_each = toset(local.jp_spokes)

  security_group_id            = aws_security_group.jp_hub_ssm_endpoint.id
  referenced_security_group_id = aws_security_group.jp_spoke_ec2[each.key].id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS inbound from jp-${each.key} EC2 SG"

  depends_on = [aws_vpc_peering_connection.jp_spoke_to_jp_hub]
}

resource "aws_vpc_security_group_ingress_rule" "sin_hub_s3_from_jp_spokes" {
  provider = aws.sin
  for_each = toset(local.jp_spokes)

  security_group_id = aws_security_group.sin_hub_s3_endpoint.id
  cidr_ipv4         = module.jp_vpcs[each.key].cidr_block
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
  description       = "HTTPS inbound from jp-${each.key} CIDR for centralized S3"
}
