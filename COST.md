# Cloud Cost Estimate — Azure Pricing Calculator Comparison (Lab 5)

Estimated monthly USD cost (East US, pay-as-you-go, 730 hrs/month) to host the **AI381 Churn API** (`churn-api`: 2 replicas, `100m` CPU / `256Mi` RAM requested each, `500m` / `512Mi` limits) with monitoring and load balancing, using Azure Pricing Calculator list rates (`https://azure.microsoft.com/pricing/calculator/`).

| Component | Azure Kubernetes Service (AKS) | Azure Container Apps (Scale-to-Zero) |
| :--- | :--- | :--- |
| **Control Plane / Platform** | \$0.00 (AKS Free Tier) | \$0.00 (Consumption Plan) |
| **Compute (2 small nodes vs. serverless)** | \$60.74 (2× `Standard_B2s`: 2 vCPU, 4 GB RAM @ ~\$30.37/mo each) | \$0.00 – \$12.00 (180K vCPU-s & 360K GiB-s/mo free; low burst traffic) |
| **Load Balancer / Ingress** | \$18.25 (Azure Standard Load Balancer + public IP) | \$0.00 (built-in Envoy HTTPS ingress) |
| **Monitoring & Logs** | \$5.00 (Azure Monitor / Log Analytics <5 GB) | \$2.00 (Log Analytics basic ingestion) |
| **Container Registry** | \$0.00 (public `ghcr.io`) | \$0.00 (public `ghcr.io`) |
| **Estimated Monthly Total** | **~\$83.99 / mo** | **~\$2.00 – \$14.00 / mo** |

## When Each Choice Wins

1. **Azure Container Apps wins for low, bursty, or class/demo workloads** because scaling to zero eliminates idle compute charges and built-in ingress removes the fixed Standard Load Balancer fee (~83–97% cheaper than AKS for a single small API).
2. **AKS wins when operating multiple microservices, custom Kubernetes operators (Argo CD, Envoy Gateway, `kube-prometheus-stack`), or strict always-warm latency SLOs** because you amortize the 2-node cluster, monitoring stack, and load balancer across many workloads with zero cold starts.
3. **Hybrid optimization:** Develop and run single-model staging endpoints on Container Apps scaled to zero, and reserve AKS with right-sized Spot/B-series nodes for production platforms sharing one control plane across multiple services.
