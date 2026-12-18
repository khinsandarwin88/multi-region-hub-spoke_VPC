resource "aws_vpc" "this" {
  cidr_block = var.cidr


  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = var.name
  }
}


resource "aws_subnet" "private" {
  for_each = var.subnets

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = each.value.az

  # Not to assign Public IP automatically to instances launched in this subnet
  map_public_ip_on_launch = false

  tags = {
    Name = "${trimsuffix(var.name, "-vpc")}-private-subnet-${each.key}"
  }
}


resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "${trimsuffix(var.name, "-vpc")}-private-rtb"
  }
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}
