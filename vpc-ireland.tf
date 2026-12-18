module "ie_vpcs" {
  source   = "./modules/vpc"
  for_each = local.ie_vpcs

  providers = {
    aws = aws.ie
  }

  name    = each.value.name
  cidr    = each.value.cidr
  subnets = each.value.subnets
}
