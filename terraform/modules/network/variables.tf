variable "name" {
  description = "Name prefix, e.g. hardened-platform-dev."
  type        = string
}

variable "cidr" {
  description = "VPC CIDR block. Must be a /16 for the subnet math in this module."
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "Number of Availability Zones. The ALB requires at least 2."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2
    error_message = "An Application Load Balancer needs subnets in at least 2 AZs."
  }
}
