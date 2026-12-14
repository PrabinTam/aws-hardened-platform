variable "name" {
  description = "Name prefix, e.g. hardened-platform-dev."
  type        = string
}

variable "cidr" {
  description = "VPC CIDR block. Must be a /16 for the subnet math in this module."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability Zones to use, by name. The ALB requires at least 2."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "An Application Load Balancer needs subnets in at least 2 AZs."
  }
}

variable "region" {
  description = "AWS region, used to build endpoint service names."
  type        = string
}

variable "interface_endpoints" {
  description = "AWS services to reach privately (interface endpoints)."
  type        = list(string)
  default     = ["ecr.api", "ecr.dkr", "logs", "monitoring"]
}

variable "endpoint_subnet_count" {
  description = "How many private subnets get endpoint network interfaces (1 keeps dev cheap)."
  type        = number
  default     = 1
}
