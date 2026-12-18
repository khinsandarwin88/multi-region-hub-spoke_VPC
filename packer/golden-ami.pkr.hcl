# =============================================================================
# packer/golden-ami.pkr.hcl
# SSM Agent "မ"ပါတဲ့ Amazon Linux 2023 Golden AMI ဆောက်တဲ့ Packer template
#
# ဘာကြောင့် SSM Agent ဖယ်ရတာလဲ?
#   AL2023 မှာ SSM Agent က အစကတည်းက ပါပြီးသား။ ဖယ်လိုက်မှ EC2 စတက်တဲ့အခါ
#   internet မရှိဘဲ Hub S3 Interface Endpoint ကနေ download/install လုပ်ပြနိုင်မယ်။
#
# ami_regions = ["ap-southeast-1", "ap-northeast-1", "eu-west-1"]
#   → AMI က regional resource ဖြစ်လို့ Singapore မှာ build ပြီးတာနဲ့
#     Tokyo နဲ့ Ireland ဆီ အလိုအလျောက် copy ကူးပေးတယ် (တစ်ခါတည်း ၃ ခု ရ)
# =============================================================================

packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = ">= 1.3.0"
    }
  }
}

source "amazon-ebs" "al2023_no_ssm" {
  region        = var.build_region
  profile       = var.aws_profile
  ami_regions   = var.ami_regions
  instance_type = "t3.micro"
  ssh_username  = "ec2-user"
  ami_name      = "golden-al2023-no-ssm-{{timestamp}}"

  source_ami_filter {
    filters = {
      name                = "al2023-ami-2023.*-x86_64"
      virtualization-type = "hvm"
      root-device-type    = "ebs"
    }
    owners      = ["amazon"]
    most_recent = true
  }

  tags = {
    Name    = "golden-al2023-no-ssm"
    Project = "hub-spoke-ssm-s3"
  }
}

build {
  sources = ["source.amazon-ebs.al2023_no_ssm"]

  provisioner "shell" {
    inline = [
      "sudo systemctl stop amazon-ssm-agent || true",
      "sudo dnf remove -y amazon-ssm-agent",
      "if rpm -q amazon-ssm-agent; then echo 'ERROR: SSM agent still installed' && exit 1; fi",
      "echo 'SSM Agent successfully removed!'"
    ]
  }
}
