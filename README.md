# AWS Cloud Infrastructure & Kubernetes Automation

A cloud infrastructure project that provisions AWS resources using
Terraform, automatically deploys a K3s Kubernetes cluster, and
configures application monitoring and centralized logging.

## Technologies

- AWS EC2, VPC, IAM, CloudWatch
- Terraform
- Kubernetes (K3s)
- Docker / Nginx
- Linux (Amazon Linux 2023)
- GitHub Actions
- Python / Boto3

## Architecture

Terraform provisions a custom AWS VPC containing:

- Public subnet hosting an EC2 instance
- Private subnet for future internal workloads
- Internet gateway and separate route tables
- Security group restricting SSH access

The EC2 instance automatically installs K3s through a startup script.

Kubernetes deploys an Nginx application using a Deployment and
ClusterIP Service, with an HTTP readiness probe.

CloudWatch monitors EC2 CPU utilization and collects K3s systemd
journal logs using the CloudWatch Agent.

## Infrastructure Automation

1. Terraform creates AWS networking, EC2 and IAM resources.
2. EC2 user data installs K3s automatically.
3. The startup script deploys the Kubernetes manifests.
4. The CloudWatch Agent installs and configures centralized logging.
5. Terraform manages an EC2 CPU utilization alarm.

## CI/CD

A GitHub Actions workflow is configured to run:

- Terraform formatting checks
- Terraform initialization and validation
- Bash startup-script checks
- Kubernetes YAML checks

The workflow currently performs validation only.
Automated deployment from GitHub Actions is not yet configured.

## Python AWS Automation

A Python/Boto3 script retrieves IAM users and access-key metadata,
calculates access-key age, flags keys older than 90 days, and
generates a CSV audit report.

The script is read-only and has been tested with sample data.

## Deployment

Prerequisites:

- AWS account and AWS CLI
- Terraform
- SSH key pair
- Access to an AWS region supporting the chosen EC2 instance type

Authenticate:

    aws login

Set the current public IP address in Git Bash:

    export TF_VAR_my_ip=$(curl -s https://checkip.amazonaws.com | tr -d '\r\n')

Deploy:

    terraform init
    terraform validate
    terraform plan
    terraform apply

Connect to EC2 using the public IP from the Terraform output.

Verify the application:

    sudo k3s kubectl get nodes
    sudo k3s kubectl get pods
    sudo k3s kubectl get services

## Monitoring

- CloudWatch CPU alarm: k3s-server-high-cpu
- CloudWatch log group: /aws/ec2/k3s-project/k3s
- Log retention: 7 days

## Cleanup

To remove Terraform-managed AWS resources:

    terraform destroy

Review the destroy plan carefully before confirming.
Some resources, including previously created log groups,
may require separate cleanup if not managed by Terraform.

## Project Status

Infrastructure provisioning, Kubernetes deployment,
EC2 initialization automation, CloudWatch monitoring,
and Python IAM auditing are implemented and tested.

GitHub Actions workflow execution remains to be verified.
