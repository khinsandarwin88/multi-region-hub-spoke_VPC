locals {
  common_tags = {
    Project   = var.project
    ManagedBy = "terraform"
  }

  # ---------------------------------------------------------------------------
  # Singapore (ap-southeast-1) - Main Region (SSM + Centralized S3)
  # ---------------------------------------------------------------------------
  sin_vpcs = {
    hub = {
      name = "sin-hub-vpc"
      cidr = "10.10.0.0/16"
      subnets = {
        "1a" = { cidr = "10.10.1.0/24", az = "ap-southeast-1a" }
        "1b" = { cidr = "10.10.2.0/24", az = "ap-southeast-1b" }
      }
    }
    spoke1 = {
      name = "sin-spoke1-vpc"
      cidr = "10.11.0.0/16"
      subnets = {
        "1a" = { cidr = "10.11.1.0/24", az = "ap-southeast-1a" }
      }
    }
    spoke2 = {
      name = "sin-spoke2-vpc"
      cidr = "10.12.0.0/16"
      subnets = {
        "1b" = { cidr = "10.12.1.0/24", az = "ap-southeast-1b" }
      }
    }
  }

  sin_spokes = ["spoke1", "spoke2"]

  # ---------------------------------------------------------------------------
  # Tokyo (ap-northeast-1) - Regional SSM Hub (1a/1c — 1b unavailable in newer accounts)
  # ---------------------------------------------------------------------------
  jp_vpcs = {
    hub = {
      name = "jp-hub-vpc"
      cidr = "10.20.0.0/16"
      subnets = {
        "1a" = { cidr = "10.20.1.0/24", az = "ap-northeast-1a" }
        "1c" = { cidr = "10.20.2.0/24", az = "ap-northeast-1c" }
      }
    }
    spoke1 = {
      name = "jp-spoke1-vpc"
      cidr = "10.21.0.0/16"
      subnets = {
        "1a" = { cidr = "10.21.1.0/24", az = "ap-northeast-1a" }
      }
    }
    spoke2 = {
      name = "jp-spoke2-vpc"
      cidr = "10.22.0.0/16"
      subnets = {
        "1c" = { cidr = "10.22.1.0/24", az = "ap-northeast-1c" }
      }
    }
  }

  jp_spokes = ["spoke1", "spoke2"]

  # ---------------------------------------------------------------------------
  # Ireland (eu-west-1) - Regional SSM Hub
  # ---------------------------------------------------------------------------
  ie_vpcs = {
    hub = {
      name = "ie-hub-vpc"
      cidr = "10.30.0.0/16"
      subnets = {
        "1a" = { cidr = "10.30.1.0/24", az = "eu-west-1a" }
        "1b" = { cidr = "10.30.2.0/24", az = "eu-west-1b" }
      }
    }
    spoke1 = {
      name = "ie-spoke1-vpc"
      cidr = "10.31.0.0/16"
      subnets = {
        "1a" = { cidr = "10.31.1.0/24", az = "eu-west-1a" }
      }
    }
    spoke2 = {
      name = "ie-spoke2-vpc"
      cidr = "10.32.0.0/16"
      subnets = {
        "1b" = { cidr = "10.32.1.0/24", az = "eu-west-1b" }
      }
    }
  }

  ie_spokes = ["spoke1", "spoke2"]
}
