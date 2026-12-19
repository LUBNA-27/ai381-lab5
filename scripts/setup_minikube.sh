#!/usr/bin/env bash
# Part 0 — Set up Minikube + Envoy Gateway + kube-prometheus-stack + Argo CD
set -euo pipefail

# Install Helm if missing
if ! command -v helm >/dev/null 2>&1; then
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
fi

# Start Minikube with metrics-server (lower to --memory=4g if RAM is tight)
minikube start --driver=docker --cpus=4 --memory=6g --addons=metrics-server
kubectl get nodes

# Install Envoy Gateway (Gateway API)
helm upgrade --install eg oci://docker.io/envoyproxy/gateway-helm \
  --version v1.9.2 -n envoy-gateway-system --create-namespace

# Install Prometheus and Grafana (kube-prometheus-stack) with Lab 5 slim values
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace -f monitoring/values.yaml

# Install Argo CD
kubectl create namespace argocd || true
kubectl apply -n argocd --server-side --force-conflicts \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

# Apply GatewayClass, base manifests, and Argo CD Application
kubectl apply -f deploy/platform/gatewayclass.yaml
kubectl apply -k deploy/base
kubectl apply -f deploy/argocd/application.yaml
kubectl get pods -A
