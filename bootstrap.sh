#!/bin/bash
set -euxo pipefail

# Install K3s
curl -sfL https://get.k3s.io | sh -

# Enable Kubernetes on startup
systemctl enable --now k3s

# Wait for Kubernetes to register its node
for i in $(seq 1 60); do
    if k3s kubectl get nodes --no-headers 2>/dev/null | grep -q .; then
        break
    fi

    echo "Waiting for Kubernetes node..."
    sleep 5
done

# Confirm the node exists and becomes ready
k3s kubectl get nodes --no-headers | grep -q .
k3s kubectl wait --for=condition=Ready nodes --all --timeout=300s

# Recreate the Kubernetes YAML files
mkdir -p /opt/kubernetes

echo '${deployment_b64}' | base64 -d > /opt/kubernetes/deployment.yaml
echo '${service_b64}' | base64 -d > /opt/kubernetes/service.yaml

# Deploy Nginx automatically
k3s kubectl apply -f /opt/kubernetes/deployment.yaml
k3s kubectl apply -f /opt/kubernetes/service.yaml

# Verify the Nginx Deployment
k3s kubectl rollout status deployment/nginx-web --timeout=300s

# Show deployed resources
k3s kubectl get pods
k3s kubectl get services
