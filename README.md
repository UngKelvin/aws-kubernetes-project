
# AWS Kubernetes Infrastructure Project

## Overview
Deployed a containerized Nginx web application on AWS
using Terraform and K3s Kubernetes.

The project demonstrates infrastructure provisioning,
Linux server administration, Kubernetes deployments,
network services, readiness probes, and rolling updates.

## Technologies
- AWS EC2 (Amazon Linux 2023)
- Terraform
- K3s Kubernetes
- Nginx
- Linux
- Git and GitHub

## Architecture
Windows PC
    |
    | Terraform
    v
AWS EC2 (t3.small)
    |
    v
K3s Kubernetes Cluster
    |
    +-- Nginx Deployment (1 replica)
    |
    +-- ClusterIP Service (Port 80)
    |
    +-- HTTP Readiness Probe

The application can be accessed locally through an SSH
tunnel without exposing HTTP ports publicly.

## Implementation
1. Provisioned an EC2 instance using Terraform.
2. Configured SSH access using an AWS security group.
3. Installed K3s on the Amazon Linux server.
4. Deployed Nginx using a Kubernetes Deployment.
5. Created a ClusterIP Service for internal networking.
6. Configured an HTTP readiness probe.
7. Tested rolling updates and rollbacks using kubectl.
8. Verified application accessibility using an SSH tunnel.

## Kubernetes Commands
kubectl get nodes
kubectl get pods
kubectl get services
kubectl rollout status deployment/nginx-web
kubectl rollout undo deployment/nginx-web

## Cleanup
Run `terraform destroy` from the project directory
when the AWS infrastructure is no longer needed.
