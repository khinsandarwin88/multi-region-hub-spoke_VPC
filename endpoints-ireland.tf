resource "aws_vpc_endpoint" "ie_ssm" {
  provider = aws.ie
  for_each = toset(local.ssm_services)

  vpc_id              = module.ie_vpcs["hub"].vpc_id
  service_name        = "com.amazonaws.eu-west-1.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = values(module.ie_vpcs["hub"].subnet_ids)
  security_group_ids  = [aws_security_group.ie_hub_ssm_endpoint.id]
  private_dns_enabled = false

  tags = {
    Name = "ie-hub-${each.key}-endpoint"
  }
}
