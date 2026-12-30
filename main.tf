
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  required_version = ">= 1.5.0"
}

provider "aws" {
  region = "us-east-1"
}

variable "my_ip" {
  description = "Your public IPv4 address"
  type        = string
}



# Register our SSH public key with AWS
variable "ssh_public_key" {
  description = "SSH public key used to access the EC2 instance"
  type        = string
}

resource "aws_key_pair" "k3s" {
  key_name   = "aws-k3s-project-key"
  public_key = var.ssh_public_key
}

# Allow SSH from your own public IP only
resource "aws_security_group" "k3s" {
  name_prefix = "aws-k3s-project-"
  description = "K3s project access"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from my computer"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}



# Create the Linux server
data "aws_ssm_parameter" "amazon_linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_instance" "k3s_server" {
  ami                  = data.aws_ssm_parameter.amazon_linux.value
  iam_instance_profile = aws_iam_instance_profile.ec2_monitoring.name
  depends_on = [
    aws_iam_role_policy_attachment.cloudwatch
  ]

  user_data = templatefile("${path.module}/bootstrap.sh", {
    deployment_b64 = base64encode(file("${path.module}/kubernetes/deployment.yaml"))
    service_b64    = base64encode(file("${path.module}/kubernetes/service.yaml"))
    cloudwatch_b64 = base64encode(file("${path.module}/cloudwatch-agent.json"))
  })

  user_data_replace_on_change = true

  instance_type               = "t3.small"
  subnet_id                   = aws_subnet.public.id
  associate_public_ip_address = true

  key_name = aws_key_pair.k3s.key_name

  vpc_security_group_ids = [
    aws_security_group.k3s.id
  ]

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  tags = {
    Name = "aws-kubernetes-project"
  }
}

output "server_public_ip" {
  value = aws_instance.k3s_server.public_ip
}
