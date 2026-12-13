# Replace the bucket name with the "state_bucket" output from bootstrap.
# Backend blocks can't use variables, so this one value is edited by hand.
terraform {
  backend "s3" {
    bucket       = "hardened-platform-tfstate-hardened-platform-tfstate-949228118087"
    key          = "envs/dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true # native S3 locking, Terraform >= 1.10
  }
}
