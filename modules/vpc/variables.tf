variable "name" {
  description = "VPC name (e.g. sin-hub-vpc)"
  type        = string
}

variable "cidr" {
  description = "VPC IPv4 CIDR block (e.g. 10.10.0.0/16)"
  type        = string
}

variable "subnets" {
  description = "Subnet map. key = AZ suffix (1a), value = { cidr, az }"
  type = map(object({
    cidr = string
    az   = string
  }))
}
