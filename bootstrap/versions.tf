terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

# Bootstrap is applied ONCE, locally, with your own admin credentials.
# It keeps its state on your machine (no backend block) because it creates
# the S3 bucket that every other Terraform config uses for remote state.
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      Component = "bootstrap"
      ManagedBy = "terraform"
    }
  }
}
