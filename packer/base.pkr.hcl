# Base server image: stock RHEL 9 + Podman + AWS CLI + ECR login helper.
# Step 3 adds STIG hardening and the OpenSCAP scan to this same build.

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
  default = "t3.small"
}

variable "git_sha" {
  type    = string
  default = "local"
}

locals {
  timestamp = formatdate("YYYYMMDD-hhmmss", timestamp())
}

# The build instance runs briefly in the account's default VPC, which has
# internet access for dnf and the AWS CLI download. The finished AMI is what
# the private servers boot from.
source "amazon-ebs" "rhel9" {
  region        = var.region
  instance_type = var.instance_type
  ssh_username  = "ec2-user"
  ami_name      = "${var.project}-base-${local.timestamp}"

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

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  tags = {
    Name      = "${var.project}-base-${local.timestamp}"
    Project   = var.project
    Stage     = "base"
    GitSha    = var.git_sha
    SourceAmi = "{{ .SourceAMI }}"
    ManagedBy = "packer"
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

  provisioner "shell" {
    script          = "${path.root}/files/install-base.sh"
    execute_command = "sudo -E bash '{{ .Path }}'"
  }

  post-processor "manifest" {
    output     = "manifest.json"
    strip_path = true
  }
}
