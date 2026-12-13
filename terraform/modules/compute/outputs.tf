output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "asg_name" {
  value = aws_autoscaling_group.app.name
}

output "app_security_group_id" {
  value = aws_security_group.app.id
}

output "ami_id" {
  value = data.aws_ami.selected.id
}

output "ami_name" {
  value = data.aws_ami.selected.name
}

output "workload_role_name" {
  value = aws_iam_role.workload.name
}
