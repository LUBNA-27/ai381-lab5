# Cloud Cost Estimate — Lab 5 (ML API) & Lab 6 (LLM Serving)

---

## 1. Lab 5 — Churn ML API on Azure (AKS vs. Azure Container Apps)

Estimated monthly USD cost (East US, pay-as-you-go, 730 hrs/month) for `churn-api` (`2` replicas, `100m` CPU / `256Mi` RAM requested each, `500m` / `512Mi` limits) using Azure Pricing Calculator list rates (`https://azure.microsoft.com/pricing/calculator/`).

| Component | Azure Kubernetes Service (AKS) | Azure Container Apps (Scale-to-Zero) |
| :--- | :--- | :--- |
| **Control Plane / Platform** | \$0.00 (AKS Free Tier) | \$0.00 (Consumption Plan) |
| **Compute (2 small nodes vs. serverless)** | \$60.74 (2× `Standard_B2s`: 2 vCPU, 4 GB RAM @ ~\$30.37/mo each) | \$0.00 – \$12.00 (180K vCPU-s & 360K GiB-s/mo free; low burst traffic) |
| **Load Balancer / Ingress** | \$18.25 (Azure Standard Load Balancer + public IP) | \$0.00 (built-in Envoy HTTPS ingress) |
| **Monitoring & Logs** | \$5.00 (Azure Monitor / Log Analytics <5 GB) | \$2.00 (Log Analytics basic ingestion) |
| **Container Registry** | \$0.00 (public `ghcr.io`) | \$0.00 (public `ghcr.io`) |
| **Estimated Monthly Total** | **~\$83.99 / mo** | **~\$2.00 – \$14.00 / mo** |

### When Each Choice Wins
1. **Azure Container Apps wins for low, bursty, or demo workloads** because scaling to zero removes idle compute charges and built-in ingress removes the fixed Standard Load Balancer fee.
2. **AKS wins when sharing a cluster across multiple microservices, operators (Argo CD, Envoy Gateway, `kube-prometheus-stack`), or strict always-warm latency SLOs.**
3. **Hybrid optimization:** Run small or staging services on Container Apps scaled to zero, and share one AKS cluster across always-on production services.

---

## 2. Lab 6 — LLM Serving Benchmark & Cost per Million Tokens (Option B)

### Pricing Formula
$$\text{cost per million tokens} = \frac{\text{price per hour}}{\text{tokens per second} \times 3600} \times 1,000,000$$

- **Cloud Size Reference (Option B / Azure Container Apps):** `2 vCPU`, `4 GiB RAM` at **\$0.216 / hour** while running (scales to zero when idle).
- **Local Hardware Detected (`llm/choose_model.py`):** No NVIDIA GPU, `15.8 GB RAM` -> selected **`qwen2.5:3b` (CPU mode)**.
- **GHCR Image:** `ghcr.io/lubna-27/ai381-lab5-llm:<short-sha>` (built by `.github/workflows/llm-image.yml`).

### Benchmark & Cost Comparison Table

| Environment | Model & Hardware | Cold Start | TTFT (c=1 / c=4) | Tokens/sec (c=1 / c=4) | Hourly Price | Cost / 1M Tokens |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Laptop (Part 1)** | `qwen2.5:3b` (CPU, 15.8 GB RAM) | *fill from local run* | *fill from `python -m llm.benchmark`* | *fill from `python -m llm.benchmark`* | \$0.00 (local) | \$0.00 (hardware owned) |
| **Cloud-Size (Part 2, Option B)** | `qwen2.5:3b` (Docker `--cpus 2 --memory 4g`) | *fill from `time docker run ...`* | *fill from `--base-url http://localhost:8003/v1`* | *fill from `--cost-per-hour 0.216`* | \$0.216 / hr (Azure Container Apps) | *printed by `llm.benchmark`* |

### Cold Start & Self-Hosting vs. Hosted API Notes
- **Cold start trade-off:** Scaling `qwen2.5:3b` to zero on Azure Container Apps costs **\$0 while idle**, but the first request after scale-down waits for the container image pull and model load into memory.
- **CPU-only queueing:** With `2 vCPU`, CPU generation runs at only a few tokens per second, and at concurrency `4` requests queue behind each other — driving up both TTFT and effective cost per million tokens.
- **When a hosted API is cheaper:** For low or spiky traffic (under a few million tokens per month), a pay-per-token hosted API is far cheaper and much faster than keeping a dedicated `2 vCPU / 4 GiB` container warm; self-hosting only wins once sustained traffic keeps the server busy or strict data-residency/privacy rules forbid sending customer data to a third party.
