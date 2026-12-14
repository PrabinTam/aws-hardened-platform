# STIG-hardened server image:
#   1. stock RHEL 9 + updates + Podman + AWS CLI + ecr-login   (install-base.sh)
#   2. DISA STIG applied with OpenSCAP remediation, documented exceptions,
#      fresh scan, and a score gate: below the threshold, no AMI is created
#      (harden-and-scan.sh)
#   3. scan results copied back to the pipeline as an artifact

packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = ">= 1.3.0"
    }
  }
}

variable "project" {
  type    = string
  default = "hardened-platform"
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "instance_type" {
  type    = string
  default = "t3.medium" # remediation and the AIDE database build are CPU-heavy
}

variable "git_sha" {
  type    = string
  default = "local"
}

variable "stig_threshold" {
  description = "Minimum OpenSCAP STIG score (0-100) for the AMI to be published."
  type        = number
  default     = 50
}

locals {
  timestamp = formatdate("YYYYMMDD-hhmmss", timestamp())
  ami_name  = "${var.project}-stig-${local.timestamp}"
}

# The build instance runs briefly in the account's default VPC, which has
# internet access for dnf and the AWS CLI download. The finished AMI is what
# the private servers boot from.
source "amazon-ebs" "rhel9" {
  region        = var.region
  instance_type = var.instance_type
  ssh_username  = "ec2-user"
  ami_name      = local.ami_name

  source_ami_filter {
    owners      = ["309956199498"] # Red Hat
    most_recent = true
    filters = {
      name                = "RHEL-9.*_HVM-*-x86_64-*-Hourly2-GP3"
      architecture        = "x86_64"
      virtualization-type = "hvm"
    }
  }

  # Only the runner's own IP may SSH to the temporary build instance.
  temporary_security_group_source_public_ip = true
  associate_public_ip_address               = true

  launch_block_device_mappings {
    device_name           = "/dev/sda1"
    volume_size           = 20
    volume_type           = "gp3"
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name          = local.ami_name
    Project       = var.project
    Stage         = "stig"
    GitSha        = var.git_sha
    SourceAmi     = "{{ .SourceAMI }}"
    StigThreshold = "${var.stig_threshold}"
    ManagedBy     = "packer"
  }

  run_tags = {
    Name    = "packer-build-${var.project}"
    Project = var.project
  }
}

build {
  sources = ["source.amazon-ebs.rhel9"]

  provisioner "file" {
    source      = "${path.root}/files/ecr-login"
    destination = "/tmp/ecr-login"
  }

  provisioner "file" {
    source      = "${path.root}/files/cloudwatch-agent.json"
    destination = "/tmp/cloudwatch-agent.json"
  }

  provisioner "file" {
    source      = "${path.root}/files/oscap-summary.py"
    destination = "/tmp/oscap-summary.py"
  }

  provisioner "shell" {
    script          = "${path.root}/files/install-base.sh"
    execute_command = "sudo -E bash '{{ .Path }}'"
  }

  # One script does hardening, scan, gate and cleanup: the STIG removes
  # passwordless sudo, so nothing after it may need root.
  provisioner "shell" {
    script           = "${path.root}/files/harden-and-scan.sh"
    execute_command  = "sudo -E bash '{{ .Path }}'"
    environment_vars = ["STIG_THRESHOLD=${var.stig_threshold}"]
    timeout          = "90m"
  }

  provisioner "file" {
    direction   = "download"
    source      = "/var/lib/compliance/results.json"
    destination = "compliance/results.json"
  }

  provisioner "file" {
    direction   = "download"
    source      = "/var/lib/compliance/report.html"
    destination = "compliance/report.html"
  }

  post-processor "manifest" {
    output     = "manifest.json"
    strip_path = true
  }
}
