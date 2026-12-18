variable "aws_profile" {
  description = "AWS CLI profile name from ~/.aws/credentials"
  type        = string
  default     = "default"
}

variable "project" {
  description = "Project name used in resource tags"
  type        = string
  default     = "hub-spoke-ssm-s3"
}
