output "dashboard_name" {
  value = aws_cloudwatch_dashboard.this.dashboard_name
}

output "log_groups" {
  value = [for g in aws_cloudwatch_log_group.server : g.name]
}
