# =============================================================================
# compute-tokyo.tf
# Tokyo Spoke1 & Spoke2 Private EC2 Instances
# =============================================================================

data "aws_ami" "jp_golden" {
  provider    = aws.jp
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

resource "aws_instance" "jp_spoke" {
  provider = aws.jp
  for_each = toset(local.jp_spokes)

  ami                         = data.aws_ami.jp_golden.id
  instance_type               = "t3.micro"
  subnet_id                   = values(module.jp_vpcs[each.key].subnet_ids)[0]
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm.name
  vpc_security_group_ids      = [aws_security_group.jp_spoke_ec2[each.key].id]
  associate_public_ip_address = false

  user_data_base64            = filebase64("${path.module}/userdata/install-ssm-agent.sh.tpl")
  user_data_replace_on_change = true

  lifecycle {
    ignore_changes = [ami]
  }

  tags = {
    Name = "jp-${each.key}-private-instance01"
  }

  depends_on = [
    aws_iam_role_policy_attachment.ssm_core,
    aws_iam_role_policy.s3_lab_read,
    aws_route.jp_spoke_to_jp_hub,
    aws_route.jp_hub_to_jp_spoke,
    aws_route.jp_spoke_to_sin_hub,
    aws_route.sin_hub_to_jp_spoke,
    aws_route53_record.jp_ssm,
    aws_route53_record.sin_s3_apex,
    aws_route53_record.sin_s3_wildcard,
    aws_route53_zone_association.jp_ssm_spokes,
    aws_route53_zone_association.sin_s3_jp_spokes,
  ]
}
