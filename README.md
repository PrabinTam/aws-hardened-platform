# Immutable, STIG-hardened application platform on AWS

Final project: an automated AWS platform that deploys a containerized app onto
STIG-hardened RHEL 9 servers. Infrastructure is defined in Terraform and every
change ships through GitHub Actions.

## Repository layout

```
bootstrap/                 One-time setup, applied locally: state bucket, GitHub OIDC role,
                           ECR repository, budget alert
terraform/
  modules/network/         VPC, public + private subnets, routing
  modules/compute/         ALB, security groups, launch template, Auto Scaling Group
  envs/dev/                The dev environment (calls the modules)
    user-data/             Server boot script (step 1: placeholder service)
.github/workflows/infra.yml  Plan on pull request, apply on merge to main
docs/screenshots/          Screenshots for the project write-up
```

## Status

- [x] Step 1: Foundation (state backend, OIDC, VPC, ALB, ASG on stock RHEL 9)
- [ ] Step 2: Application container, app pipeline, VPC endpoints
- [ ] Step 3: Hardened AMI pipeline (Packer, Ansible, OpenSCAP)
- [ ] Step 4: Checkov, prod approval, rolling deploys, CloudWatch
- [ ] Step 5: Validation and documentation

## Design decisions

- **No stored AWS keys.** GitHub Actions assumes an IAM role through OIDC. The
  role is limited to this repository and can only manage IAM roles named
  `hardened-platform-workload-*` with two approved AWS managed policies.
- **Servers are private.** They have no public IPs and no route to the
  internet. The only inbound path is the ALB, on the app port.
- **IMDSv2 required, encrypted root volumes, locked default security group.**
- **State in S3** with versioning, encryption, TLS-only access and native
  S3 locking (`use_lockfile`).

## Teardown

Between work sessions, destroy only the environment (it bills by the hour):

```bash
cd terraform/envs/dev && terraform destroy
```

The bootstrap resources cost almost nothing and stay in place. For a full
teardown at the end of the project, destroy dev first (its state lives in the
bootstrap bucket), then in `bootstrap/main.tf` replace the bucket's
`lifecycle { prevent_destroy = true }` block with `force_destroy = true`, run
`terraform apply`, then `terraform destroy`. AMIs built by Packer are not
managed by Terraform; deregister them and delete their snapshots separately.
