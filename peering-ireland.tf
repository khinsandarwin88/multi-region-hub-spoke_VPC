# --- Same-region: ie-spoke <-> ie-hub ---
resource "aws_vpc_peering_connection" "ie_spoke_to_ie_hub" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  vpc_id      = module.ie_vpcs[each.key].vpc_id
  peer_vpc_id = module.ie_vpcs["hub"].vpc_id
  auto_accept = true

  tags = {
    Name = "pcx-ie-${each.key}-to-ie-hub"
  }
}

resource "aws_route" "ie_spoke_to_ie_hub" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  route_table_id            = module.ie_vpcs[each.key].route_table_id
  destination_cidr_block    = module.ie_vpcs["hub"].cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.ie_spoke_to_ie_hub[each.key].id
}

resource "aws_route" "ie_hub_to_ie_spoke" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  route_table_id            = module.ie_vpcs["hub"].route_table_id
  destination_cidr_block    = module.ie_vpcs[each.key].cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.ie_spoke_to_ie_hub[each.key].id
}

# --- Cross-region: ie-spoke <-> sin-hub (S3) ---
resource "aws_vpc_peering_connection" "ie_spoke_to_sin_hub" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  vpc_id      = module.ie_vpcs[each.key].vpc_id
  peer_vpc_id = module.sin_vpcs["hub"].vpc_id
  peer_region = "ap-southeast-1"

  tags = {
    Name = "pcx-ie-${each.key}-to-sin-hub"
  }
}

resource "aws_vpc_peering_connection_accepter" "sin_accept_ie_spoke" {
  provider = aws.sin
  for_each = toset(local.ie_spokes)

  vpc_peering_connection_id = aws_vpc_peering_connection.ie_spoke_to_sin_hub[each.key].id
  auto_accept               = true

  tags = {
    Name = "pcx-ie-${each.key}-to-sin-hub"
  }
}

resource "aws_route" "ie_spoke_to_sin_hub" {
  provider = aws.ie
  for_each = toset(local.ie_spokes)

  route_table_id            = module.ie_vpcs[each.key].route_table_id
  destination_cidr_block    = module.sin_vpcs["hub"].cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.ie_spoke_to_sin_hub[each.key].id

  depends_on = [aws_vpc_peering_connection_accepter.sin_accept_ie_spoke]
}

resource "aws_route" "sin_hub_to_ie_spoke" {
  provider = aws.sin
  for_each = toset(local.ie_spokes)

  route_table_id            = module.sin_vpcs["hub"].route_table_id
  destination_cidr_block    = module.ie_vpcs[each.key].cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.ie_spoke_to_sin_hub[each.key].id

  depends_on = [aws_vpc_peering_connection_accepter.sin_accept_ie_spoke]
}
