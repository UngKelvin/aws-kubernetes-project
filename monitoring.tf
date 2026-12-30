# Monitor EC2 CPU utilization
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name        = "k3s-server-high-cpu"
  alarm_description = "CPU usage above 80% for 10 minutes"

  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  threshold           = 80

  metric_name = "CPUUtilization"
  namespace   = "AWS/EC2"
  statistic   = "Average"
  period      = 300

  dimensions = {
    InstanceId = aws_instance.k3s_server.id
  }

  treat_missing_data = "notBreaching"

  tags = {
    Name = "k3s-cpu-alarm"
  }
}
