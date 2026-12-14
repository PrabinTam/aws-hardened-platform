#!/bin/bash
# Tears down everything this project created, in the safe order:
#   1. dev environment (its state lives in the bootstrap bucket)
#   2. bootstrap (state bucket, OIDC provider, CI role, ECR repo, budget)
#   3. AMIs and snapshots built by Packer (not managed by Terraform)
#   4. stragglers: log groups recreated by the agent, Packer leftovers
# Run from the repository root:  ./scripts/teardown.sh
# Terraform asks for "yes" before each destroy.
set -uo pipefail
REPO_ROOT=$(pwd)
export AWS_PROFILE=${AWS_PROFILE:-admin}
REGION=${AWS_REGION:-us-east-1}

aws sts get-caller-identity --query Arn --output text || { echo "Not logged in: run aws login --remote --profile admin"; exit 1; }

echo "== 1. Destroying the dev environment"
terraform -chdir="$REPO_ROOT/terraform/envs/dev" init -input=false >/dev/null
terraform -chdir="$REPO_ROOT/terraform/envs/dev" destroy

echo "== 2. Destroying the bootstrap"
if grep -q "prevent_destroy = true" "$REPO_ROOT/bootstrap/main.tf"; then
  echo "bootstrap/main.tf still has prevent_destroy on the state bucket."
  echo "Replace it with force_destroy = true, run terraform apply in bootstrap/, then rerun this script."
  exit 1
fi
terraform -chdir="$REPO_ROOT/bootstrap" destroy

echo "== 3. Deleting project AMIs and their snapshots"
for ami in $(aws ec2 describe-images --region "$REGION" --owners self \
    --filters "Name=name,Values=hardened-platform-*" --query 'Images[].ImageId' --output text); do
  snaps=$(aws ec2 describe-images --region "$REGION" --image-ids "$ami" \
    --query 'Images[].BlockDeviceMappings[].Ebs.SnapshotId' --output text)
  echo "  $ami ($snaps)"
  aws ec2 deregister-image --region "$REGION" --image-id "$ami"
  for s in $snaps; do aws ec2 delete-snapshot --region "$REGION" --snapshot-id "$s"; done
done

echo "== 4. Cleaning up stragglers"
for g in $(aws logs describe-log-groups --region "$REGION" --log-group-name-prefix /hardened-platform \
    --query 'logGroups[].logGroupName' --output text); do
  echo "  log group $g"; aws logs delete-log-group --region "$REGION" --log-group-name "$g"; done
for i in $(aws ec2 describe-instances --region "$REGION" --filters "Name=tag:Name,Values=packer-build-*" \
    "Name=instance-state-name,Values=pending,running,stopped" --query 'Reservations[].Instances[].InstanceId' --output text); do
  echo "  Packer instance $i"; aws ec2 terminate-instances --region "$REGION" --instance-ids "$i" >/dev/null
  aws ec2 wait instance-terminated --region "$REGION" --instance-ids "$i"; done
for k in $(aws ec2 describe-key-pairs --region "$REGION" --query 'KeyPairs[?starts_with(KeyName,`packer`)].KeyName' --output text); do
  echo "  key pair $k"; aws ec2 delete-key-pair --region "$REGION" --key-name "$k"; done
for g in $(aws ec2 describe-security-groups --region "$REGION" --query 'SecurityGroups[?starts_with(GroupName,`packer`)].GroupId' --output text); do
  echo "  security group $g"; aws ec2 delete-security-group --region "$REGION" --group-id "$g"; done

echo "Teardown finished. Now run: ./scripts/teardown-verify.sh"
