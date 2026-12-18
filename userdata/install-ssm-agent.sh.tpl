#!/bin/bash
# =============================================================================
# userdata/install-ssm-agent.sh.tpl
# EC2 စတက်တဲ့အခါ internet မသုံးဘဲ Singapore S3 Interface Endpoint ကနေ
# amazon-ssm-agent.rpm ကို download လုပ်ပြီး install လုပ်တဲ့ script
#
# 1) Retry loop ထည့်ထားတယ် — boot အစောပိုင်းမှာ DNS/peering မready သေးရင် ပြန်စမ်းဖို့
# 2) dnf install မသုံးဘဲ rpm -Uvh သုံးတယ် — dnf က internet repo ကို ရှာပြီး timeout ဖြစ်နိုင်လို့
# =============================================================================
exec > /var/log/user-data-ssm.log 2>&1
set -euo pipefail

SSM_URL="https://s3.ap-southeast-1.amazonaws.com/amazon-ssm-ap-southeast-1/latest/linux_amd64/amazon-ssm-agent.rpm"
RPM_PATH="/tmp/amazon-ssm-agent.rpm"

echo "$(date): Starting SSM Agent installation via Singapore S3 Interface Endpoint..."

for attempt in {1..6}; do
  echo "$(date): Attempt $attempt - downloading from $SSM_URL"
  if curl -fsSL --connect-timeout 10 --max-time 60 -o "$RPM_PATH" "$SSM_URL"; then
    echo "$(date): Download succeeded!"
    break
  fi
  if [ "$attempt" -eq 6 ]; then
    echo "$(date): ERROR - failed after 6 attempts"
    exit 1
  fi
  sleep 10
done

rpm -Uvh "$RPM_PATH"
systemctl enable --now amazon-ssm-agent
systemctl status amazon-ssm-agent --no-pager || true
echo "$(date): SSM Agent install complete!"
