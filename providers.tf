provider "aws" {
  alias   = "sin"
  region  = "ap-southeast-1" # Singapore (main region)
  profile = var.aws_profile

  default_tags {
    tags = local.common_tags
  }
}

provider "aws" {
  alias   = "jp"
  region  = "ap-northeast-1" # Tokyo
  profile = var.aws_profile

  default_tags {
    tags = local.common_tags
  }
}

provider "aws" {
  alias   = "ie"
  region  = "eu-west-1" # Ireland
  profile = var.aws_profile

  default_tags {
    tags = local.common_tags
  }
}
