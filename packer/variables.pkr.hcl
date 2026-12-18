# =============================================================================
# packer/variables.pkr.hcl
# =============================================================================

variable "aws_profile" {
  type    = string
  default = "default"
}

variable "build_region" {
  type        = string
  description = "Region where Packer launches the temporary build EC2 (must have Default VPC with internet)"
  default     = "ap-southeast-1"
}

variable "ami_regions" {
  type        = list(string)
  description = "Regions to copy the Golden AMI to (Singapore, Tokyo, Ireland)"
  default     = ["ap-southeast-1", "ap-northeast-1", "eu-west-1"]
}
