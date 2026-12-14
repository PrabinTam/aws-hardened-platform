#!/bin/bash
# Checks every region for anything that could still be billed, plus the
# project's global resources. A region is printed only if something exists.
# Expected result: no region sections, and "none" for every global line.
export AWS_PROFILE=${AWS_PROFILE:-admin}
ACCOUNT=$(aws sts get-caller-identity --query Account --output text) || exit 1
echo "Account: $ACCOUNT"

for r in $(aws ec2 describe-regions --query 'Regions[].RegionName' --output text); do
  out=""
  v=$(aws ec2 describe-instances --region $r --filters "Name=instance-state-name,Values=pending,running,stopping,stopped" --query 'Reservations[].Instances[].InstanceId' --output text); [ -n "$v" ] && out+="  instances: $v\n"
  v=$(aws ec2 describe-volumes --region $r --query 'Volumes[].VolumeId' --output text); [ -n "$v" ] && out+="  EBS volumes: $v\n"
  v=$(aws ec2 describe-snapshots --region $r --owner-ids self --query 'Snapshots[].SnapshotId' --output text); [ -n "$v" ] && out+="  snapshots: $v\n"
  v=$(aws ec2 describe-images --region $r --owners self --query 'Images[].[ImageId,Name]' --output text | tr '\n' ' '); [ -n "$v" ] && out+="  AMIs: $v\n"
  v=$(aws ec2 describe-addresses --region $r --query 'Addresses[].PublicIp' --output text); [ -n "$v" ] && out+="  Elastic IPs: $v\n"
  v=$(aws ec2 describe-nat-gateways --region $r --filter "Name=state,Values=pending,available" --query 'NatGateways[].NatGatewayId' --output text); [ -n "$v" ] && out+="  NAT gateways: $v\n"
  v=$(aws ec2 describe-vpc-endpoints --region $r --query 'VpcEndpoints[].VpcEndpointId' --output text); [ -n "$v" ] && out+="  VPC endpoints: $v\n"
  v=$(aws elbv2 describe-load-balancers --region $r --query 'LoadBalancers[].LoadBalancerName' --output text 2>/dev/null); [ -n "$v" ] && out+="  load balancers: $v\n"
  v=$(aws ecr describe-repositories --region $r --query 'repositories[].repositoryName' --output text 2>/dev/null); [ -n "$v" ] && out+="  ECR repos: $v\n"
  v=$(aws logs describe-log-groups --region $r --log-group-name-prefix /hardened-platform --query 'logGroups[].logGroupName' --output text 2>/dev/null); [ -n "$v" ] && out+="  log groups: $v\n"
  v=$(aws cloudwatch describe-alarms --region $r --alarm-name-prefix hardened-platform --query 'MetricAlarms[].AlarmName' --output text 2>/dev/null); [ -n "$v" ] && out+="  alarms: $v\n"
  v=$(aws cloudwatch list-dashboards --region $r --dashboard-name-prefix hardened-platform --query 'DashboardEntries[].DashboardName' --output text 2>/dev/null); [ -n "$v" ] && out+="  dashboards: $v\n"
  [ -n "$out" ] && echo -e "== $r ==\n$out"
done

echo "== global =="
echo "  S3 buckets:  $(aws s3 ls | grep -i hardened || echo none)"
echo "  IAM roles:   $(aws iam list-roles --query 'Roles[?starts_with(RoleName,`hardened`)].RoleName' --output text | grep . || echo none)"
echo "  OIDC:        $(aws iam list-open-id-connect-providers --query 'OpenIDConnectProviderList[].Arn' --output text | grep . || echo none)"
echo "  budgets:     $(aws budgets describe-budgets --account-id $ACCOUNT --query 'Budgets[?starts_with(BudgetName,`hardened`)].BudgetName' --output text 2>/dev/null | grep . || echo none)"
echo "Sweep finished."
