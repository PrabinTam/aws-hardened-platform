variable "project" {
  type    = string
  default = "hardened-platform"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "availability_zones" {
  description = "Must match the zones the VPC already uses, or the subnets are rebuilt."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "desired_capacity" {
  type    = number
  default = 2
}

variable "deploy_app" {
  description = "false = stock RHEL AMI + placeholder service; true = our base AMI + the app container."
  type        = bool
  default     = false
}

variable "app_image_tag" {
  description = "Image tag in ECR to run, e.g. 0.1.0-a1b2c3d (printed by the app pipeline)."
  type        = string
  default     = ""

  validation {
    condition     = !var.deploy_app || var.app_image_tag != ""
    error_message = "Set app_image_tag when deploy_app is true."
  }
}
