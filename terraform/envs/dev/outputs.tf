output "app_url" {
  value = "http://${module.compute.alb_dns_name}"
}

output "asg_name" {
  value = module.compute.asg_name
}

output "ami" {
  value = "${module.compute.ami_name} (${module.compute.ami_id})"
}

output "running" {
  value = var.deploy_app ? "app ${var.app_image_tag}" : "step 1 placeholder"
}

output "dashboard_url" {
  value = "https://${var.region}.console.aws.amazon.com/cloudwatch/home?region=${var.region}#dashboards/dashboard/${module.observability.dashboard_name}"
}
