variable "project" {
  description = "Short name used as a prefix for every resource."
  type        = string
  default     = "hardened-platform"
}

variable "region" {
  description = "AWS region for the whole project."
  type        = string
  default     = "us-east-1"
}

variable "github_repo" {
  description = "GitHub repository allowed to assume the CI role, as OWNER/REPO."
  type        = string
}

variable "budget_email" {
  description = "Email address that receives AWS Budgets alerts."
  type        = string
}

variable "budget_limit_usd" {
  description = "Monthly spend limit for the budget alert, in USD."
  type        = string
  default     = "25"
}

variable "github_sub_repo" {
  description = "Repository part of the OIDC sub claim, if GitHub sends IDs (OWNER@ID/REPO@ID). Defaults to github_repo."
  type        = string
  default     = null
}
