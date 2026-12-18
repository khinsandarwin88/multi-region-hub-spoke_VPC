output "vpc_id" {
  value = aws_vpc.this.id
}

output "cidr_block" {
  value = aws_vpc.this.cidr_block
}

output "subnet_ids" {
  description = "{ \"1a\" = subnet-xxx, \"1b\" = subnet-yyy }"
  value       = { for k, s in aws_subnet.private : k => s.id }
}

output "subnet_cidrs" {
  description = "Map of AZ suffix to private subnet CIDR (used for Security Group rules)"
  value       = { for k, s in aws_subnet.private : k => s.cidr_block }
}

output "route_table_id" {
  value = aws_route_table.private.id
}
