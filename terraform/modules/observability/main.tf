# -----------------------------------------------------------------------------
# Log groups. Names match packer/files/cloudwatch-agent.json. Created here so
# they have a retention period and are removed by terraform destroy.
# -----------------------------------------------------------------------------
locals {
  log_groups = ["messages", "secure", "audit", "cloud-init"]
}

resource "aws_cloudwatch_log_group" "server" {
  for_each = toset(local.log_groups)

  name              = "/${var.project}/${each.value}"
  retention_in_days = var.log_retention_days
}

# -----------------------------------------------------------------------------
# Alarm: any unhealthy target for 3 minutes. No notification target; it shows
# state in the console (add an SNS topic to get emails).
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_metric_alarm" "unhealthy_hosts" {
  alarm_name          = "${var.name}-unhealthy-hosts"
  alarm_description   = "At least one app server failed load balancer health checks for 3 minutes"
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 3
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = var.alb_arn_suffix
    TargetGroup  = var.target_group_arn_suffix
  }
}

# -----------------------------------------------------------------------------
# Dashboard: traffic, errors, latency, healthy servers, CPU, memory, app logs.
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = var.name

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "Requests and errors (load balancer)"
          region = var.region
          stat   = "Sum"
          period = 60
          view   = "timeSeries"

          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", var.alb_arn_suffix],
            [".", "HTTPCode_Target_5XX_Count", ".", "."],
            [".", "HTTPCode_ELB_5XX_Count", ".", "."],
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "Healthy vs unhealthy servers"
          region = var.region
          stat   = "Maximum"
          period = 60
          view   = "timeSeries"

          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", "LoadBalancer", var.alb_arn_suffix, "TargetGroup", var.target_group_arn_suffix],
            [".", "UnHealthyHostCount", ".", ".", ".", "."],
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 8
        height = 6

        properties = {
          title  = "Response time (seconds)"
          region = var.region
          stat   = "Average"
          period = 60
          view   = "timeSeries"

          metrics = [
            ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", var.alb_arn_suffix],
          ]
        }
      },
      {
        type   = "metric"
        x      = 8
        y      = 6
        width  = 8
        height = 6

        properties = {
          title  = "CPU (Auto Scaling group)"
          region = var.region
          stat   = "Average"
          period = 60
          view   = "timeSeries"

          metrics = [
            ["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.asg_name],
          ]
        }
      },
      {
        type   = "metric"
        x      = 16
        y      = 6
        width  = 8
        height = 6

        properties = {
          title  = "Memory used % (CloudWatch agent)"
          region = var.region
          period = 60
          view   = "timeSeries"

          metrics = [
            [{ expression = "SEARCH('{CWAgent,InstanceId} MetricName=\"mem_used_percent\"', 'Average', 60)", id = "mem" }],
          ]
        }
      },
      {
        type   = "log"
        x      = 0
        y      = 12
        width  = 24
        height = 8

        properties = {
          title  = "App container logs"
          region = var.region
          view   = "table"
          query  = "SOURCE '/${var.project}/messages' | fields @timestamp, @logStream, @message | filter @message like /webapp|gunicorn/ | sort @timestamp desc | limit 50"
        }
      },
    ]
  })
}
