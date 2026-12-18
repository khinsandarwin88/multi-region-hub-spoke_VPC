# Multi-Region Hub-and-Spoke VPC Architecture: Regional SSM & Centralized S3 Interface Endpoints

Terraform and Packer lab demonstrating private AWS Systems Manager (SSM) Session Manager access and centralized cross-region Amazon S3 access across **Singapore (`ap-southeast-1`)**, **Tokyo (`ap-northeast-1`)**, and **Ireland (`eu-west-1`)** — with **no Internet Gateway, no NAT Gateway, and no public IP addresses**.

---

## Architecture Overview

![Multi-Region Hub-and-Spoke Architecture](docs/architecture.png)

> **Excalidraw Diagram:** [View detailed architecture in Excalidraw](https://link.excalidraw.com/your-excalidraw-link)

```mermaid
flowchart TB
  subgraph SG["Singapore (ap-southeast-1) — Main Region"]
    SGH["sin-hub-vpc (10.10.0.0/16)<br/>SSM x3 + S3 Interface Endpoints (Multi-AZ)"]
    SGS1["sin-spoke1-vpc (10.11.0.0/16)"]
    SGS2["sin-spoke2-vpc (10.12.0.0/16)"]
    S3B[("S3 Bucket<br/>hellocloud.txt")]
  end
  subgraph JP["Tokyo (ap-northeast-1)"]
    JPH["jp-hub-vpc (10.20.0.0/16)<br/>SSM x3 Interface Endpoints (Multi-AZ)"]
    JPS1["jp-spoke1-vpc (10.21.0.0/16)"]
    JPS2["jp-spoke2-vpc (10.22.0.0/16)"]
  end
  subgraph IE["Ireland (eu-west-1)"]
    IEH["ie-hub-vpc (10.30.0.0/16)<br/>SSM x3 Interface Endpoints (Multi-AZ)"]
    IES1["ie-spoke1-vpc (10.31.0.0/16)"]
    IES2["ie-spoke2-vpc (10.32.0.0/16)"]
  end

  SGS1 --- SGH
  SGS2 --- SGH
  JPS1 --- JPH
  JPS2 --- JPH
  IES1 --- IEH
  IES2 --- IEH

  JPS1 -. "Cross-region peering (S3 only)" .- SGH
  JPS2 -.- SGH
  IES1 -.- SGH
  IES2 -.- SGH
  SGH --> S3B
```

### Key Design Decisions

1. **Why SSM Endpoints Must Be Regional (Stage 1 vs Stage 2):**
   - An EC2 instance's SSM Agent always queries its local region's endpoint (`ssm.<local-region>.amazonaws.com`).
   - A Singapore SSM endpoint (`ssm.ap-southeast-1.amazonaws.com`) cannot serve Tokyo or Ireland instances due to both DNS name mismatch and TLS certificate validation.
   - Therefore, each region has its own Hub VPC hosting `ssm`, `ssmmessages`, and `ec2messages` interface endpoints across 2 Availability Zones.
2. **Why S3 Can Be Centralized Cross-Region:**
   - S3 clients explicitly target a region (`s3.ap-southeast-1.amazonaws.com`).
   - Tokyo and Ireland spokes peer cross-region with `sin-hub-vpc` and associate with Singapore's S3 Route 53 Private Hosted Zone (PHZ), allowing all 6 spoke instances to download packages and objects from Singapore S3 privately.
   - *(Note: VPC Peering is non-transitive, so spokes peer directly with `sin-hub-vpc` rather than routing through their local hubs. At larger scale, AWS Transit Gateway or regional S3 endpoints can replace cross-region peering.)*
3. **Why `private_dns_enabled = false` + Route 53 PHZ:**
   - AWS-managed private DNS on an interface endpoint only works inside the Hub VPC and is not shared over VPC peering.
   - Disabling it and managing Route 53 PHZs with **Alias A records** (including both **apex** and **wildcard `*.s3.ap-southeast-1.amazonaws.com`** for S3) enables private DNS resolution across all associated Hub and Spoke VPCs.

---

## CIDR Plan

| Region | VPC Name | CIDR | Private Subnets |
|---|---|---|---|
| Singapore (`ap-southeast-1`) | `sin-hub-vpc` | `10.10.0.0/16` | `10.10.1.0/24` (1a), `10.10.2.0/24` (1b) |
| Singapore (`ap-southeast-1`) | `sin-spoke1-vpc` | `10.11.0.0/16` | `10.11.1.0/24` (1a) |
| Singapore (`ap-southeast-1`) | `sin-spoke2-vpc` | `10.12.0.0/16` | `10.12.1.0/24` (1b) |
| Tokyo (`ap-northeast-1`) | `jp-hub-vpc` | `10.20.0.0/16` | `10.20.1.0/24` (1a), `10.20.2.0/24` (1c) |
| Tokyo (`ap-northeast-1`) | `jp-spoke1-vpc` | `10.21.0.0/16` | `10.21.1.0/24` (1a) |
| Tokyo (`ap-northeast-1`) | `jp-spoke2-vpc` | `10.22.0.0/16` | `10.22.1.0/24` (1c) |
| Ireland (`eu-west-1`) | `ie-hub-vpc` | `10.30.0.0/16` | `10.30.1.0/24` (1a), `10.30.2.0/24` (1b) |
| Ireland (`eu-west-1`) | `ie-spoke1-vpc` | `10.31.0.0/16` | `10.31.1.0/24` (1a) |
| Ireland (`eu-west-1`) | `ie-spoke2-vpc` | `10.32.0.0/16` | `10.32.1.0/24` (1b) |

---

## Security & Least-Privilege Controls

- **Separated Endpoint Security Groups:** `*-hub-ssm-endpoint-sg` and `sin-hub-s3-endpoint-sg` are separated so Tokyo and Ireland spokes can reach **only** the Singapore S3 endpoint, not Singapore SSM endpoints.
- **SG Referencing vs CIDR:** Same-region peering uses `referenced_security_group_id` between Spoke EC2 SGs and Hub Endpoint SGs. Cross-region peering uses explicit spoke/hub subnet CIDRs (as AWS SG referencing is limited to same-region peering).
- **Stateful Endpoint SGs:** No outbound egress rules are added on Hub Endpoint SGs.
- **Shared IAM Role:** A single global IAM role (`shared-ec2-ssm-role`) with `AmazonSSMManagedInstanceCore` and bucket-scoped `s3:GetObject` / `s3:ListBucket` permissions on the lab bucket.

---

## DNS Resolution Comparison: Route 53 PHZ vs Route 53 Resolver

| Criteria | Route 53 Private Hosted Zone (Used Here) | Route 53 Resolver (Inbound + Outbound + Rules) |
|---|---|---|
| **Complexity** | Low (zones, alias records, VPC associations) | High (inbound/outbound endpoints, forwarding rules, UDP/TCP 53 SGs) |
| **Cost** | Low (~\$0.50/zone/month + queries) | High (~\$0.125/hr per ENI; min 2 ENIs per endpoint ≈ \$180+/month per pair) |
| **Hub `private_dns_enabled`** | Must be `false` | Can remain `true` (AWS-managed) |
| **Multi-Account Scale** | Requires per-VPC association authorization | Forwarding rules can be shared via AWS RAM |
| **Hybrid (On-Premises DNS)** | Not supported | Supported (forwards DNS between on-prem and AWS) |
| **Troubleshooting** | Simple (check PHZ association & alias target) | More moving parts (endpoints, rules, SGs, routes) |

**When to choose which:** Use **PHZ** for AWS-only Hub-and-Spoke architectures to minimize cost and complexity. Use **Route 53 Resolver** when integrating with on-premises DNS or managing centralized forwarding across many AWS accounts.

---

## Deployment

### Prerequisites
- Terraform >= 1.5
- Packer >= 1.10
- AWS CLI v2 + Session Manager plugin

### 1. Build the Golden AMI (without SSM Agent)

Packer builds an Amazon Linux 2023 AMI in `ap-southeast-1`, removes `amazon-ssm-agent`, and copies the image to `ap-northeast-1` and `eu-west-1` via `ami_regions`:

```bash
cd packer
packer init .
packer build .
```

### 2. Deploy Infrastructure

```bash
cd ..
terraform init
terraform apply
```

At boot, every private EC2 instance runs `userdata/install-ssm-agent.sh.tpl`, downloading `amazon-ssm-agent.rpm` from `s3.ap-southeast-1.amazonaws.com` through the centralized Singapore S3 Interface Endpoint and installing it with `rpm -Uvh`.

---

## Verification

### 1. Verify SSM Registration (All 3 Regions)

```bash
for r in ap-southeast-1 ap-northeast-1 eu-west-1; do
  echo "=== $r ==="
  aws ssm describe-instance-information --region "$r" \
    --query "InstanceInformationList[].{ID:InstanceId,Ping:PingStatus,Agent:AgentVersion}" \
    --output table
done
```

### 2. Connect & Verify Inside Private Instances

```bash
terraform output
aws ssm start-session --target <instance-id> --region <region>
```

Inside the instance:

```bash
# 1. Local SSM endpoints resolve to local Hub private IPs (2 AZs)
nslookup ssm.<region>.amazonaws.com

# 2. S3 resolves to Singapore Hub private IPs (10.10.1.x / 10.10.2.x)
nslookup s3.ap-southeast-1.amazonaws.com
nslookup <s3-bucket-name>.s3.ap-southeast-1.amazonaws.com

# 3. Verify SSM agent installed via S3 endpoint at boot
sudo cat /var/log/user-data-ssm.log

# 4. Read hellocloud.txt privately from Singapore S3
aws s3 cp s3://<s3-bucket-name>/hellocloud.txt - --region ap-southeast-1

# 5. Confirm zero internet access (expected to time out)
curl -I --connect-timeout 5 https://www.google.com
```

---

## Cleanup

```bash
terraform destroy
```

Remember to deregister the custom Packer AMIs and delete their associated EBS snapshots in `ap-southeast-1`, `ap-northeast-1`, and `eu-west-1` if no longer needed.
