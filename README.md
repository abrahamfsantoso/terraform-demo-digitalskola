# DigitalSkola Cloud Infrastructure Demo

Multi-session cloud infrastructure demos using Terraform. Each session is independent and lives in its own folder.

---

## Structure

```
terraform/
├── 01-multicloud/     # Session 1: AWS + GCP VMs connected via site-to-site VPN
│   ├── aws/
│   └── gcp/
└── 02-gitops/         # Session 2 & 3: EKS + ArgoCD + Guestbook app (HPA included)
```

---

## Prerequisites

| Tool | Purpose |
|------|---------|
| Terraform >= 1.0 | Infrastructure provisioning |
| AWS CLI | AWS credentials + SSM access |
| gcloud CLI | GCP credentials |
| kubectl | Kubernetes access (sessions 2-3) |

**AWS credentials:**
```bash
aws configure
```

**GCP credentials:**
```bash
gcloud auth application-default login
gcloud services enable compute.googleapis.com --project=terraform-demo-377910
```

---

## Session 1 — Multi-Cloud (AWS + GCP)

Provisions an AWS EC2 (Ubuntu 24.04) and a GCP Compute Engine VM (Debian 12) connected via a site-to-site IPsec VPN tunnel. The demo proves private IP connectivity across clouds.

**SSH key (one-time setup):**
```bash
ssh-keygen -t rsa -b 4096 -f ~/.ssh/multicloud-demo -N ""
```

### Deploy

```bash
# Step 1 — GCP: create VPC + VM + VPN gateway
cd terraform/01-multicloud/gcp
terraform init && terraform apply
GCP_IP=$(terraform output -raw vpn_gateway_ip)

# Step 2 — AWS: create VPC + VM + VPN connection
cd ../aws
terraform init && terraform apply -var="gcp_vpn_ip=$GCP_IP"
AWS_TUNNEL=$(terraform output -raw vpn_tunnel1_address)
AWS_PSK=$(terraform output -raw vpn_tunnel1_preshared_key)

# Step 3 — GCP: complete the VPN tunnel
cd ../gcp
terraform apply -var="aws_tunnel_ip=$AWS_TUNNEL" -var="preshared_key=$AWS_PSK"
```

### Demo

```bash
# SSH into AWS instance (3 options)
ssh -i ~/.ssh/multicloud-demo ubuntu@$(terraform output -raw instance_public_ip)
aws ssm start-session --target <instance-id> --region us-east-1
# AWS Console → EC2 → Connect → EC2 Instance Connect

# SSH into GCP instance
gcloud compute ssh multicloud-demo-vm --zone=us-central1-a --project=terraform-demo-377910

# Ping across clouds using private IPs (traffic flows through VPN tunnel)
ping <GCP_PRIVATE_IP>   # run from AWS VM
ping <AWS_PRIVATE_IP>   # run from GCP VM
```

### Destroy

```bash
cd terraform/01-multicloud/gcp && terraform destroy
cd terraform/01-multicloud/aws && terraform destroy
```

---

## Session 2 — GitOps with ArgoCD

Provisions an EKS cluster with ArgoCD and deploys the guestbook app via GitOps.
Metrics Server is also installed, so the same cluster is reused for session 3.

> **Note:** EKS takes ~15 minutes to provision. Run this ahead of the session.

### Deploy

```bash
cd terraform/02-gitops
terraform init && terraform apply
```

### Connect

```bash
# Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name gitops-demo

# Get ArgoCD URL (wait ~2 min after apply for LoadBalancer)
kubectl get svc argocd-server -n argocd -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Get ArgoCD admin password
kubectl get secret argocd-initial-admin-secret -n argocd \
  -o jsonpath='{.data.password}' | base64 -d
```

Login with username `admin` and the password above.

### Demo — GitOps & Self-healing

```bash
# Watch pods live
kubectl get pods -n guestbook -w

# Self-healing demo: manually delete a pod, watch ArgoCD restore it
kubectl delete pod <pod-name> -n guestbook

# GitOps demo: push a change to guestbook/ in the repo
# → ArgoCD auto-detects and syncs within ~3 minutes
```

ArgoCD is configured with `selfHeal: true` — any manual change to the cluster
is automatically reverted to match the git state.

---

## Session 3 — Autoscaling (Kubernetes HPA)

No new infrastructure needed — reuses the EKS cluster from session 2.

### Demo — HPA Scaling

```bash
# Get app URL
kubectl get svc guestbook-ui -n guestbook \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Watch HPA and pods in separate terminals
kubectl get hpa -n guestbook -w
kubectl get pods -n guestbook -w

# Trigger load to cause scale-up (replace APP_URL)
while true; do curl -s http://<APP_URL>; done
```

HPA scales 1 → 5 pods at 50% CPU utilization. Stop the load and watch it scale back down.

### Destroy (both sessions 2 & 3)

```bash
cd terraform/02-gitops && terraform destroy
```

---

## Cost Estimate (while running)

| Session | Main cost drivers | Approx/hr |
|---------|------------------|-----------|
| 01-multicloud | 2x t3.micro + e2-micro + VPN tunnel | ~$0.15 |
| 02 & 03 | EKS cluster + 2x t3.medium nodes | ~$0.20 |

Destroy resources after each session to avoid ongoing charges.
