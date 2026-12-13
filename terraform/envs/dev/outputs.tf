output "app_url" {
  value = "http://${module.compute.alb_dns_name}"
}

output "asg_name" {
  value = module.compute.asg_name
}

output "ami" {
  value = "${module.compute.ami_name} (${module.compute.ami_id})"
}
