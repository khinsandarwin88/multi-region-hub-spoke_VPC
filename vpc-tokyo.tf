module "jp_vpcs" {
  source   = "./modules/vpc"
  for_each = local.jp_vpcs

  providers = {
    aws = aws.jp
  }

  name    = each.value.name
  cidr    = each.value.cidr
  subnets = each.value.subnets
}
