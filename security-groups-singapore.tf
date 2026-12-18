# =============================================================================
# security-groups-singapore.tf
# Least-privilege Security Groups (Singapore)
#
# 3 Key Rules (incorporated from feedback):
#   1) Separate SGs for the SSM endpoint and S3 endpoint
#      → Ensures Tokyo/Ireland can only access S3 later, not the Singapore SSM endpoint
#   2) Use "SG referencing" instead of CIDR since it is same-region peering
#      (referenced_security_group_id) → Only EC2 instances with that SG can access it
#   3) No Outbound (egress) rules on the Endpoint SGs
#      → Because Security Groups are stateful, return traffic for incoming requests
#        is automatically allowed
# =============================================================================

# -----------------------------------------------------------------------------
# 1. Spoke EC2 Security Groups (one for each: spoke1, spoke2)
#    Inbound = None (SSH port 22 is completely closed)
#    Outbound = TCP 443 → only to Hub SSM SG and Hub S3 SG
#    (No outbound DNS port 53 rule needed — AmazonProvidedDNS 10.x.0.2 bypasses SGs)
# -----------------------------------------------------------------------------
resource "aws_security_group" "sin_spoke_ec2" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  name        = "sin-${each.key}-ec2-sg"
  description = "Private EC2 in sin-${each.key}: HTTPS to Hub endpoints only"
  vpc_id      = module.sin_vpcs[each.key].vpc_id

  tags = {
    Name = "sin-${each.key}-ec2-sg"
  }
}

resource "aws_vpc_security_group_egress_rule" "sin_spoke_to_ssm" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  security_group_id            = aws_security_group.sin_spoke_ec2[each.key].id
  referenced_security_group_id = aws_security_group.sin_hub_ssm_endpoint.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS outbound to Singapore Hub SSM endpoints"

  depends_on = [aws_vpc_peering_connection.sin_spoke_to_sin_hub]
}

resource "aws_vpc_security_group_egress_rule" "sin_spoke_to_s3" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  security_group_id            = aws_security_group.sin_spoke_ec2[each.key].id
  referenced_security_group_id = aws_security_group.sin_hub_s3_endpoint.id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS outbound to Singapore Hub S3 endpoint"

  depends_on = [aws_vpc_peering_connection.sin_spoke_to_sin_hub]
}

# -----------------------------------------------------------------------------
# 2. Hub SSM Endpoint Security Group (ssm, ssmmessages, ec2messages
# -----------------------------------------------------------------------------
resource "aws_security_group" "sin_hub_ssm_endpoint" {
  provider = aws.sin

  name        = "sin-hub-ssm-endpoint-sg"
  description = "Allow HTTPS inbound from Singapore spokes to SSM endpoints"
  vpc_id      = module.sin_vpcs["hub"].vpc_id

  tags = {
    Name = "sin-hub-ssm-endpoint-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "sin_hub_ssm_from_spokes" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  security_group_id            = aws_security_group.sin_hub_ssm_endpoint.id
  referenced_security_group_id = aws_security_group.sin_spoke_ec2[each.key].id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS inbound from sin-${each.key} EC2 SG"

  depends_on = [aws_vpc_peering_connection.sin_spoke_to_sin_hub]
}

# -----------------------------------------------------------------------------
# 3. Hub S3 Endpoint Security Group 
# -----------------------------------------------------------------------------
resource "aws_security_group" "sin_hub_s3_endpoint" {
  provider = aws.sin

  name        = "sin-hub-s3-endpoint-sg"
  description = "Allow HTTPS inbound from Singapore (and later Tokyo/Ireland) spokes to S3 endpoint"
  vpc_id      = module.sin_vpcs["hub"].vpc_id

  tags = {
    Name = "sin-hub-s3-endpoint-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "sin_hub_s3_from_sin_spokes" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  security_group_id            = aws_security_group.sin_hub_s3_endpoint.id
  referenced_security_group_id = aws_security_group.sin_spoke_ec2[each.key].id
  ip_protocol                  = "tcp"
  from_port                    = 443
  to_port                      = 443
  description                  = "HTTPS inbound from sin-${each.key} EC2 SG"

  depends_on = [aws_vpc_peering_connection.sin_spoke_to_sin_hub]
}
