resource "aws_vpc_endpoint" "jp_ssm" {
  provider = aws.jp
  for_each = toset(local.ssm_services)

  vpc_id              = module.jp_vpcs["hub"].vpc_id
  service_name        = "com.amazonaws.ap-northeast-1.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = values(module.jp_vpcs["hub"].subnet_ids)
  security_group_ids  = [aws_security_group.jp_hub_ssm_endpoint.id]
  private_dns_enabled = false

  tags = {
    Name = "jp-hub-${each.key}-endpoint"
  }
}
