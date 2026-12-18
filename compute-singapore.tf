data "aws_ami" "sin_golden" {
  provider    = aws.sin
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["golden-al2023-no-ssm-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_instance" "sin_spoke" {
  provider = aws.sin
  for_each = toset(local.sin_spokes)

  ami                         = data.aws_ami.sin_golden.id
  instance_type               = "t3.micro"
  subnet_id                   = values(module.sin_vpcs[each.key].subnet_ids)[0]
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm.name
  vpc_security_group_ids      = [aws_security_group.sin_spoke_ec2[each.key].id]
  associate_public_ip_address = false

  user_data_base64            = filebase64("${path.module}/userdata/install-ssm-agent.sh.tpl")
  user_data_replace_on_change = true

  # Prevent replacing the running EC2 instance when a new AMI is built
  lifecycle {
    ignore_changes = [ami]
  }

  tags = {
    Name = "sin-${each.key}-private-instance01"
  }

  depends_on = [
    aws_iam_role_policy_attachment.ssm_core,
    aws_iam_role_policy.s3_lab_read,
    aws_route.sin_spoke_to_sin_hub,
    aws_route.sin_hub_to_sin_spoke,
    aws_route53_record.sin_ssm,
    aws_route53_record.sin_s3_apex,
    aws_route53_record.sin_s3_wildcard,
    aws_route53_zone_association.sin_ssm_spokes,
    aws_route53_zone_association.sin_s3_sin_spokes,
  ]
}
