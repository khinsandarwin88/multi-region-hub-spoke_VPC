output "s3_bucket_name" {
  description = "S3 bucket name for testing hellocloud.txt"
  value       = aws_s3_bucket.lab.id
}

output "sin_ssm_commands" {
  description = "AWS CLI commands to connect to Singapore EC2 instances via Session Manager"
  value = {
    for k, i in aws_instance.sin_spoke :
    k => "aws ssm start-session --target ${i.id} --region ap-southeast-1 --profile ${var.aws_profile}"
  }
}

output "jp_ssm_commands" {
  description = "AWS CLI commands to connect to Tokyo EC2 instances via Session Manager"
  value = {
    for k, i in aws_instance.jp_spoke :
    k => "aws ssm start-session --target ${i.id} --region ap-northeast-1 --profile ${var.aws_profile}"
  }
}

output "ie_ssm_commands" {
  description = "AWS CLI commands to connect to Ireland EC2 instances via Session Manager"
  value = {
    for k, i in aws_instance.ie_spoke :
    k => "aws ssm start-session --target ${i.id} --region eu-west-1 --profile ${var.aws_profile}"
  }
}
