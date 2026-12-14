variable "name" {
  description = "Name prefix, e.g. hardened-platform-dev."
  type        = string
}

variable "project" {
  description = "Project name; log group names match the agent config baked into the AMI."
  type        = string
}

variable "region" {
  type = string
}

variable "alb_arn_suffix" {
  type = string
}

variable "target_group_arn_suffix" {
  type = string
}

variable "asg_name" {
  type = string
}

variable "log_retention_days" {
  type    = number
  default = 7
}
