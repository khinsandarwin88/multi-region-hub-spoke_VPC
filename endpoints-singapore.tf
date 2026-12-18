locals {
  ssm_services = ["ssm", "ssmmessages", "ec2messages"]
}

resource "aws_vpc_endpoint" "sin_ssm" {
  provider = aws.sin
  for_each = toset(local.ssm_services)

  vpc_id              = module.sin_vpcs["hub"].vpc_id
  service_name        = "com.amazonaws.ap-southeast-1.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = values(module.sin_vpcs["hub"].subnet_ids) # for both AZs (HA)   
  security_group_ids  = [aws_security_group.sin_hub_ssm_endpoint.id]
  private_dns_enabled = false

  tags = {
    Name = "sin-hub-${each.key}-endpoint"
  }
}

resource "aws_vpc_endpoint" "sin_s3" {
  provider = aws.sin

  vpc_id              = module.sin_vpcs["hub"].vpc_id
  service_name        = "com.amazonaws.ap-southeast-1.s3"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = values(module.sin_vpcs["hub"].subnet_ids) # for both AZs (HA) 
  security_group_ids  = [aws_security_group.sin_hub_s3_endpoint.id]
  private_dns_enabled = false

  tags = {
    Name = "sin-hub-s3-endpoint"
  }
}
