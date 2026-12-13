# Immutable, STIG-hardened application platform on AWS

Final project: an automated AWS platform that deploys a containerized app onto
STIG-hardened RHEL 9 servers. Infrastructure is defined in Terraform and every
change ships through GitHub Actions.

## Repository layout

```
bootstrap/                 One-time setup, applied locally: state bucket, GitHub OIDC role,
                           ECR repository, budget alert
terraform/
  modules/network/         VPC, public + private subnets, routing, VPC endpoints
  modules/compute/         ALB, security groups, server IAM role, launch template, ASG
  envs/dev/                The dev environment (calls the modules)
    terraform.tfvars       What dev runs: deploy_app + app_image_tag
    user-data/             Boot scripts: placeholder (step 1), webapp Quadlet (step 2)
app/                       Flask app + Containerfile (python:3.12-slim)
<<<<<<< HEAD
packer/                    STIG-hardened AMI: RHEL 9 + Podman + AWS CLI + ecr-login,
                           OpenSCAP STIG remediation, scan and score gate
.github/workflows/
  infra.yml                Terraform: plan on PR, apply on merge
  app.yml                  Build + smoke test on PR; push to ECR on merge
  image.yml                Packer validate on PR; build + scan + gate AMI on merge
=======
packer/                    Base AMI: RHEL 9 + Podman + AWS CLI + ecr-login
.github/workflows/
  infra.yml                Terraform: plan on PR, apply on merge
  app.yml                  Build + smoke test on PR; push to ECR on merge
  image.yml                Packer validate on PR; build AMI on merge
>>>>>>> 9b0f697 (Step 2: app, base AMI, VPC endpoints)
docs/screenshots/          Screenshots for the project write-up
```

## Status

- [x] Step 1: Foundation (state backend, OIDC, VPC, ALB, ASG on stock RHEL 9)
- [x] Step 2: Application container, app pipeline, base AMI, VPC endpoints
<<<<<<< HEAD
- [x] Step 3: Hardened AMI pipeline (Packer, OpenSCAP STIG remediation and score gate)
=======
- [ ] Step 3: Hardened AMI pipeline (Packer, Ansible, OpenSCAP)
>>>>>>> 9b0f697 (Step 2: app, base AMI, VPC endpoints)
- [ ] Step 4: Checkov, prod approval, rolling deploys, CloudWatch
- [ ] Step 5: Validation and documentation

## Design decisions

- **No stored AWS keys.** GitHub Actions assumes an IAM role through OIDC. The
  role is limited to this repository and can only manage IAM roles named
  `hardened-platform-workload-*` with two approved AWS managed policies.
- **Servers are private.** They have no public IPs and no route to the
  internet. The only inbound path is the ALB, on the app port.
- **IMDSv2 required, encrypted root volumes, locked default security group.**
- **One path to production.** The app and image pipelines only publish
  artifacts. What the servers run is set in `envs/dev/terraform.tfvars` and
  changed through reviewed pull requests to the infra pipeline.
- **No NAT gateway.** Servers reach ECR through interface endpoints and S3
  through a free gateway endpoint; they still have no internet route.
- **Containers as systemd services.** Podman Quadlet runs the app, restarts it
  on failure, and kills it when its health check fails.
<<<<<<< HEAD
- **Compliance gate.** The image build applies the DISA STIG profile with
  OpenSCAP remediation, scans again, and fails below the score threshold, so a
  non-compliant AMI never exists. Exceptions are listed on the image in
  `/var/lib/compliance/exceptions.txt` and shown at `/compliance`.
- **Host networking for the app container.** The STIG disables IP forwarding
  and enables firewalld; host networking avoids both, with port 8080 opened as
  a documented exception.
=======
>>>>>>> 9b0f697 (Step 2: app, base AMI, VPC endpoints)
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
