module "sin_vpcs" {
  source   = "./modules/vpc"
  for_each = local.sin_vpcs

  providers = {
    aws = aws.sin
  }

  name    = each.value.name
  cidr    = each.value.cidr
  subnets = each.value.subnets
}
