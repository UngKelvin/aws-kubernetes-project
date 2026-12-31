# AWS Cloud Infrastructure & Kubernetes Automation

A hands-on AWS infrastructure project built with Terraform, Kubernetes (K3s), GitHub Actions, and Python. It provisions a custom VPC and EC2 instance, automatically configures a single-node Kubernetes cluster, and integrates monitoring, centralized logging, and remote Terraform state management.

**Focus:** Infrastructure as Code · Cloud Networking · Linux Automation · Kubernetes Operations · Observability

## Technology Stack

| Area | Technologies |
| --- | --- |
| Cloud | AWS EC2, VPC, IAM, S3, CloudWatch |
| Infrastructure as Code | Terraform |
| Containers & orchestration | Kubernetes (K3s), Nginx |
| Automation & CI | Bash, GitHub Actions, Python, Boto3 |
| Operating system | Amazon Linux 2023 |

## Architecture

```mermaid
flowchart TB
    DEV["Developer workstation<br/>Terraform CLI"]
    GH["GitHub repository<br/>Actions: validation only"]
    S3[("Amazon S3<br/>Terraform state + lockfile")]

    subgraph AWS["AWS — us-east-1"]
        subgraph VPC["Custom VPC — 10.0.0.0/16"]
            IGW["Internet Gateway"]
            subgraph PUB["Public subnet — 10.0.1.0/24"]
                EC2["EC2 — Amazon Linux 2023<br/>IAM instance profile"]
                K3S["Single-node K3s"]
                NGINX["Nginx Deployment<br/>ClusterIP Service + readiness probe"]
                EC2 --> K3S --> NGINX
            end
            subgraph PRIV["Private subnet — 10.0.2.0/24"]
                FUTURE["Reserved for future workloads<br/>No NAT gateway"]
            end
            IGW -->|"Public subnet default route"| EC2
        end
        CW["CloudWatch<br/>EC2 CPU alarm + K3s journal logs"]
    end

    DEV -->|"Provision infrastructure"| VPC
    DEV <-->|"Remote state"| S3
    DEV -->|"Git push"| GH
    EC2 -->|"K3s logs via CloudWatch Agent"| CW
    EC2 -.->|"CPU metrics"| CW
```

The **public subnet** hosts the K3s EC2 instance and has a route to an Internet Gateway. SSH ingress is restricted to a configured public IPv4 address. The **private subnet** is provisioned for future workloads and has no outbound NAT route. The Nginx service uses **ClusterIP**, so the application is internal to the cluster rather than exposed publicly.

## Features

### Terraform Infrastructure

- Provisions a custom VPC (`10.0.0.0/16`) with public and private subnets, route tables, and an Internet Gateway.
- Creates an Amazon Linux 2023 `t3.small` EC2 instance, security group, SSH key-pair registration, and IAM instance profile.
- Keeps Terraform state in a private S3 bucket with encryption, bucket versioning, and native S3 lockfile support.
- Uses a restricted SSH ingress rule based on the supplied public IPv4 address.

### Automated Kubernetes Deployment

- EC2 user data runs `bootstrap.sh` during instance provisioning.
- The script installs K3s, waits for the Kubernetes node to become Ready, and applies the Nginx Deployment and Service manifests.
- Nginx includes an HTTP readiness probe, and the bootstrap checks rollout status.
- Kubernetes manifests are stored in [`kubernetes/`](kubernetes/).

### CloudWatch Monitoring and Logging

- A Terraform-managed CloudWatch alarm monitors EC2 CPU utilization.
- The EC2 instance uses an IAM role with the `CloudWatchAgentServerPolicy` managed policy; no static AWS keys are placed on the instance.
- The CloudWatch Agent is installed during bootstrap and forwards K3s systemd journal events to `/aws/ec2/k3s-project/k3s` with a seven-day retention configuration.

### GitHub Actions CI

The [AWS Infrastructure CI](.github/workflows/terraform.yml) workflow runs on pushes and pull requests to `main` and checks:

- `terraform fmt -check -recursive`
- `terraform init -backend=false` and `terraform validate`
- Bash syntax, shebang, and LF line endings for `bootstrap.sh`
- Kubernetes manifest structure using Python and PyYAML

**CI validation has passed successfully.** The workflow checks configuration; it **does not** deploy or modify AWS infrastructure.

### Python IAM Audit

[`automation/iam_audit.py`](automation/iam_audit.py) uses Boto3 to list IAM users and access-key metadata, calculate key age, and export a CSV report identifying access keys older than 90 days for review. It is **read-only** and does not rotate or delete credentials.

The live account query completed successfully with no IAM user access keys found. A sample-data test verified the age-threshold logic; this is not a full integration test with nonempty AWS results.

## Repository Structure

```text
.github/workflows/terraform.yml   # CI validation

automation/
  iam_audit.py                   # Read-only IAM access-key report
  test_iam_audit.py              # Sample-data age-check test

kubernetes/
  deployment.yaml                # Nginx Deployment and readiness probe
  service.yaml                   # Internal ClusterIP Service

backend.tf                       # S3 backend configuration
bootstrap.sh                     # K3s, app, and monitoring bootstrap
cloudwatch-agent.json           # K3s journal collection

iam.tf                          # EC2 monitoring IAM role/profile
main.tf                         # Provider, variables, EC2, SSH access
monitoring.tf                   # CloudWatch CPU alarm
network.tf                      # VPC, subnets, routes, IGW
```

## Deploying the Infrastructure

> **Note:** This repository's `backend.tf` references the S3 state bucket used for the original deployment. If deploying in a different AWS account, create your **own** private, versioned S3 state bucket and update `backend.tf` before `terraform init`. Do not attempt to reuse someone else's state bucket.

### Prerequisites

- An AWS account with the required permissions and AWS CLI configured/authenticated
- Terraform installed
- An SSH key pair on your local computer
- An existing private S3 bucket for Terraform remote state with versioning and appropriate access permissions

The configuration targets **`us-east-1`**. AWS resources can incur charges.

### 1. Clone and authenticate

```bash
git clone https://github.com/UngKelvin/aws-kubernetes-project.git
cd aws-kubernetes-project
aws login
aws sts get-caller-identity
```

### 2. Supply Terraform variables

For Git Bash on Windows or a Unix shell:

```bash
export TF_VAR_my_ip=$(curl -s https://checkip.amazonaws.com | tr -d '\r\n')
```

Register the **public** half of your SSH key. Create a local, ignored `terraform.tfvars` file:

```hcl
ssh_public_key = "ssh-ed25519 REPLACE_WITH_YOUR_PUBLIC_KEY your-computer"
```

The public key can be viewed locally with `cat ~/.ssh/aws-k3s-key.pub` if that is the path where you generated it. **Never commit your private SSH key or Terraform state files.**

### 3. Initialize and plan

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Review the plan before continuing. On an existing deployment, unexpected replacements should be investigated rather than applied.

### 4. Deploy

```bash
terraform apply
```

Terraform provisions AWS resources and passes the bootstrap script to EC2 user data. The initial K3s setup and Nginx deployment run on the instance during startup.

### 5. Verify Kubernetes

Get the instance's current public IP from AWS (or a refreshed Terraform output), then connect using your **own** SSH private key. On the EC2 instance:

```bash
sudo k3s kubectl get nodes
sudo k3s kubectl get pods
sudo k3s kubectl get services
sudo k3s kubectl rollout status deployment/nginx-web
```

Because Nginx is a `ClusterIP` service, it is not directly reachable from the public Internet.

## Running the IAM Audit

With local AWS credentials configured:

```bash
python -m pip install boto3
python automation/iam_audit.py
python automation/test_iam_audit.py
```

The generated report is written to `automation/reports/iam_audit.csv` and excluded from Git. The AWS identity running the audit needs permission to list IAM users and access-key metadata.

## Operations and Cost Management

- **Monitoring:** Review the `k3s-server-high-cpu` CloudWatch alarm and `/aws/ec2/k3s-project/k3s` log group in AWS.
- **Pausing compute:** Stop the EC2 instance when it is not needed. Stopped EC2 instances do not accrue normal compute charges, but EBS storage, S3, and retained CloudWatch logs can still incur charges.
- **Resuming:** Start the EC2 instance and retrieve its *current* public IP using `aws ec2 describe-instances`. The instance's auto-assigned public IP may change after a stop/start.
- **Cleanup:** `terraform destroy` removes Terraform-managed infrastructure after reviewing the destroy plan. The separately created S3 state bucket and any unmanaged CloudWatch log groups may remain and need separate review/cleanup.

## Project Scope

This is a **single-node K3s infrastructure and operations project**, not a production-grade highly available Kubernetes deployment. The private subnet is currently unused, Nginx is internal-only, and GitHub Actions performs validation rather than deployment. The focus is repeatable provisioning, networking, bootstrap automation, monitoring, and troubleshooting.
