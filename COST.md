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
- **GHCR Image:** `ghcr.io/lubna-27/ai381-lab5-llm:f57d6e7` (built by `.github/workflows/llm-image.yml`).

### Benchmark & Cost Comparison Table

| Environment | Model & Hardware | Cold Start | TTFT (c=1 / c=4) | Tokens/sec (c=1 / c=4) | Hourly Price | Cost / 1M Tokens |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Laptop (Part 1)** | `qwen2.5:3b` (CPU, 15.8 GB host RAM, ~7.6 GiB Docker RAM) | N/A (kept warm via `OLLAMA_KEEP_ALIVE=-1`) | `0.10 s` / `14.31 s` median (`0.13 s` / `14.71 s` worst) | `10.7` / `13.9` | \$0.00 (local) | \$0.00 (hardware owned) |
| **Cloud-Size (Part 2, Option B)** | `qwen2.5:3b` (Docker `--cpus 2 --memory 4g`, `OOMKilled: false`) | `2.78 s` (`/v1/models` 200) / `27.62 s` (first answer) | `0.32 s` / `46.08 s` median (`0.40 s` / `47.67 s` worst) | `3.7` / `4.3` | \$0.216 / hr (Azure Container Apps) | \$16.20 (c=1) / \$13.94 (c=4) |

### Measured Observations & Self-Hosting vs. Hosted API Notes
- **Cold start trade-off:** Scaling `qwen2.5:3b` to zero on Azure Container Apps costs **\$0 while idle**, and `/v1/models` became ready in **`2.78 s`** locally (image already pulled), while loading the model into RAM took **`27.62 s`** until the first completed response.
- **CPU-only queueing (measured):** On `2 vCPU / 4 GiB`, raising concurrency from `1` to `4` increased median TTFT by ~144× (`0.32 s` → `46.08 s`) while total throughput barely moved (`3.7` → `4.3 tok/s`), proving the container is compute-bound on CPU (`OOMKilled: false`).
- **When a hosted API is cheaper:** At **`\$13.94–\$16.20` per 1M output tokens** on a continuously running `2 vCPU / 4 GiB` CPU container, pay-per-token hosted APIs for comparable small models are far cheaper and dramatically faster for low or bursty traffic. Self-hosting only wins once sustained traffic saturates faster hardware (e.g., GPU) or strict privacy/data-residency rules forbid sending customer data to a third party.
