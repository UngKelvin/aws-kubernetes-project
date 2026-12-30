# IAM role for the EC2 monitoring agent
resource "aws_iam_role" "ec2_monitoring" {
  name = "k3s-ec2-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

# Give CloudWatch Agent permission to send logs
resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.ec2_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# Allow EC2 to use the role
resource "aws_iam_instance_profile" "ec2_monitoring" {
  name = "k3s-ec2-monitoring-profile"
  role = aws_iam_role.ec2_monitoring.name
}
