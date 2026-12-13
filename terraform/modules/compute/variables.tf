variable "name" {
  description = "Name prefix, e.g. hardened-platform-dev. Keep it under 26 characters (ALB name limit)."
  type        = string
}

variable "vpc_id" {
  type = string
}

variable "vpc_cidr" {
  description = "Servers may call HTTPS endpoints inside this range."
  type        = string
}

variable "s3_prefix_list_id" {
  description = "Prefix list of the S3 gateway endpoint."
  type        = string
}

variable "ami_id" {
  description = "AMI every server boots from."
  type        = string
}

variable "workload_role_name" {
  description = "Name for the server IAM role and instance profile. Must start with <project>-workload-."
  type        = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "min_size" {
  type    = number
  default = 2
}

variable "max_size" {
  type    = number
  default = 4
}

variable "desired_capacity" {
  type    = number
  default = 2
}

variable "app_port" {
  type    = number
  default = 8080
}

variable "health_check_path" {
  type    = string
  default = "/health"
}

variable "user_data" {
  description = "Boot script for the servers (plain text, encoded here)."
  type        = string
}

variable "tags" {
  description = "Extra tags for instances and volumes (provider default_tags don't reach them)."
  type        = map(string)
  default     = {}
}
