resource "aws_vpc_peering_connection" "sin_spoke_to_sin_hub" {
  provider = aws.sin
  for_each = toset(local.sin_spokes) # "spoke1", "spoke2"

  vpc_id      = module.sin_vpcs[each.key].vpc_id # requester = spoke
  peer_vpc_id = module.sin_vpcs["hub"].vpc_id    # accepter  = hub

  # same account + same region ဖြစ်လို့ တစ်ခါတည်း accept လုပ်လို့ရ
  # (cross-region ဆိုရင် auto_accept မရ — Phase 4 မှာ accepter resource သီးသန့် သုံးမယ်)
  auto_accept = true

  tags = {
    Name = "pcx-sin-${each.key}-to-sin-hub"
  }
}


resource "aws_route" "sin_spoke_to_sin_hub" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  route_table_id            = module.sin_vpcs[each.key].route_table_id
  destination_cidr_block    = module.sin_vpcs["hub"].cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.sin_spoke_to_sin_hub[each.key].id
}


resource "aws_route" "sin_hub_to_sin_spoke" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  route_table_id            = module.sin_vpcs["hub"].route_table_id
  destination_cidr_block    = module.sin_vpcs[each.key].cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.sin_spoke_to_sin_hub[each.key].id
}

