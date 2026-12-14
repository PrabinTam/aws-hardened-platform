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
  modules/observability/   CloudWatch log groups, dashboard, unhealthy-host alarm
  envs/dev/                The dev environment (calls the modules)
    terraform.tfvars       What dev runs: deploy_app + app_image_tag
    user-data/             Boot scripts: placeholder (step 1), webapp Quadlet (step 2)
app/                       Flask app + Containerfile (python:3.12-slim)
packer/                    STIG-hardened AMI: RHEL 9 + Podman + AWS CLI + ecr-login + CloudWatch agent,
                           OpenSCAP STIG remediation, scan and score gate
.github/workflows/
  infra.yml                Terraform: fmt + Checkov + plan on PR, apply on merge
  app.yml                  Build + smoke test on PR; push to ECR on merge
  image.yml                Packer validate on PR; build + scan + gate AMI on merge
.checkov.yaml              Checkov settings and documented skips
docs/screenshots/          Screenshots for the project write-up
```

## Status

- [x] Step 1: Foundation (state backend, OIDC, VPC, ALB, ASG on stock RHEL 9)
- [x] Step 2: Application container, app pipeline, base AMI, VPC endpoints
- [x] Step 3: Hardened AMI pipeline (Packer, OpenSCAP STIG remediation and score gate)
- [x] Step 4: Checkov, dev approval, CloudWatch logs, metrics, dashboard and alarm (single dev environment)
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
- **Compliance gate.** The image build applies the DISA STIG profile with
  OpenSCAP remediation, scans again, and fails below the score threshold, so a
  non-compliant AMI never exists. Exceptions are listed on the image in
  `/var/lib/compliance/exceptions.txt` and shown at `/compliance`.
- **Host networking for the app container.** The STIG disables IP forwarding
  and enables firewalld; host networking avoids both, with port 8080 opened as
  a documented exception.
- **Security scan on every change.** Checkov scans the Terraform on each pull
  request. The 11 skipped checks are listed with reasons in `.checkov.yaml`
  (mostly: no domain or TLS certificate, and cost choices for a short-lived
  environment).
- **Logs without internet access.** The CloudWatch agent ships system,
  security, audit and app logs through private `logs` and `monitoring`
  endpoints.
- **Single environment.** The project runs one `dev` environment with a
  required approval; a production environment would reuse the same modules.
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
