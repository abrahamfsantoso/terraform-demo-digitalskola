# DigitalSkola Cloud Infrastructure Demo

Multi-session cloud infrastructure demos using Terraform. Each session is independent and lives in its own folder.

---

## Structure

```
terraform/
├── 01-multicloud/     # Session 1: AWS + GCP VMs connected via site-to-site VPN
│   ├── aws/
│   └── gcp/
└── 02-gitops/         # Session 2, 3 & 4: EKS + ArgoCD + HPA + Canary
```

---

## Prerequisites

| Tool | Purpose |
|------|---------|
| Terraform >= 1.0 | Infrastructure provisioning |
| AWS CLI | AWS credentials + EKS access |
| kubectl | Kubernetes access |
| kubectl argo rollouts plugin | Canary demo (`kubectl argo rollouts`) |

**AWS credentials:**
```bash
aws configure --profile terraform
```

**Install kubectl argo rollouts plugin (once):**
```bash
curl -LO https://github.com/argoproj/argo-rollouts/releases/latest/download/kubectl-argo-rollouts-linux-amd64
chmod +x kubectl-argo-rollouts-linux-amd64
sudo mv kubectl-argo-rollouts-linux-amd64 /usr/local/bin/kubectl-argo-rollouts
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
# SSH into AWS instance
ssh -i ~/.ssh/multicloud-demo ubuntu@$(terraform output -raw instance_public_ip)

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

## Sessions 2, 3 & 4 — GitOps + Autoscaling + Canary Deployment

One cluster, three demos. All provisioned together with a single `terraform apply`.

> **Note:** EKS takes ~15 minutes to provision. Run this ahead of the session.

### Deploy (all sessions)

```bash
cd terraform/02-gitops
terraform init
terraform apply
```

After apply completes, configure kubectl and apply the two remaining manifests:

```bash
# Configure kubectl
aws eks update-kubeconfig --region us-east-1 --name gitops-demo --profile terraform

# Unset any stale env credentials first
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_SECURITY_TOKEN

# Apply ArgoCD guestbook app
cat > /tmp/argocd-app.yaml <<'EOF'
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: guestbook
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/abrahamfsantoso/argocd-example-apps
    targetRevision: master
    path: guestbook
  destination:
    server: https://kubernetes.default.svc
    namespace: guestbook
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
    - CreateNamespace=true
EOF
AWS_PROFILE=terraform kubectl apply -f /tmp/argocd-app.yaml

# Apply canary demo app
AWS_PROFILE=terraform kubectl apply -f canary-rollout.yaml
```

### Connect

```bash
# Get ArgoCD URL (wait ~2 min after apply for LoadBalancer)
AWS_PROFILE=terraform kubectl get svc argocd-server -n argocd \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Get ArgoCD admin password
AWS_PROFILE=terraform kubectl get secret argocd-initial-admin-secret -n argocd \
  -o jsonpath='{.data.password}' | base64 -d
```

Login with username `admin` and the password above.

---

## Session 2 — GitOps with ArgoCD

### Demo — GitOps & Self-healing

```bash
# Watch pods live
AWS_PROFILE=terraform kubectl get pods -n guestbook -w

# Self-healing: manually delete a pod, watch ArgoCD restore it
AWS_PROFILE=terraform kubectl delete pod -n guestbook \
  $(kubectl get pods -n guestbook -o name | head -1)

# GitOps: push a change to guestbook/ in the repo
# → ArgoCD auto-detects and syncs within ~3 minutes
```

ArgoCD is configured with `selfHeal: true` — any manual change is automatically reverted to match git state.

---

## Session 3 — Autoscaling (HPA + Cluster Autoscaler)

Two levels of autoscaling are deployed:
- **HPA** — scales pods (1 → 5) when CPU > 50%
- **Cluster Autoscaler** — scales nodes when pods can't be scheduled

### Demo — HPA

```bash
# Terminal 1: watch HPA
AWS_PROFILE=terraform kubectl get hpa php-apache -n hpa-demo -w

# Terminal 2: watch pods scale
AWS_PROFILE=terraform kubectl get pods -n hpa-demo -w

# Terminal 3: generate load
AWS_PROFILE=terraform kubectl run load-generator \
  --image=busybox:1.28 --restart=Never -it --rm -- \
  /bin/sh -c 'while true; do wget -q -O- http://php-apache.hpa-demo.svc.cluster.local; done'
```

Watch HPA scale pods from 1 → up to 5. Stop the load generator (`Ctrl+C`) and watch it scale back down after ~5 minutes.

### Demo — Cluster Autoscaler

```bash
# Watch nodes
AWS_PROFILE=terraform kubectl get nodes -w

# Watch CA logs
AWS_PROFILE=terraform kubectl logs -n kube-system \
  -l app.kubernetes.io/name=aws-cluster-autoscaler -f
```

When HPA tries to schedule more pods than the node can fit, CA automatically provisions a new EC2 node. When load drops, CA terminates the extra node after ~10 minutes.

---

## Session 4 — Canary Deployment (Argo Rollouts)

The canary-demo app starts on the `blue` image (stable). The demo walks through a controlled traffic shift to the `green` image.

### Demo — Canary Release

```bash
# Terminal 1: watch rollout status live
AWS_PROFILE=terraform kubectl argo rollouts get rollout canary-demo \
  -n canary-demo --watch

# Terminal 2: trigger the canary release (switch to green image)
AWS_PROFILE=terraform kubectl argo rollouts set image canary-demo \
  rollouts-demo=argoproj/rollouts-demo:green -n canary-demo
```

Traffic shifts automatically through these steps:

| Step | Traffic to green | Action |
|------|-----------------|--------|
| 1 | 20% | Pauses — **manual promote required** |
| 2 | 40% | Auto-advances after 30s |
| 3 | 60% | Auto-advances after 30s |
| 4 | 80% | Auto-advances after 30s |
| 5 | 100% | Rollout complete |

```bash
# Promote canary past the manual pause (step 1 → step 2)
AWS_PROFILE=terraform kubectl argo rollouts promote canary-demo -n canary-demo

# Abort canary and roll back to blue at any point
AWS_PROFILE=terraform kubectl argo rollouts abort canary-demo -n canary-demo
```

### Argo Rollouts Dashboard (optional)

```bash
AWS_PROFILE=terraform kubectl port-forward svc/argo-rollouts-dashboard \
  3100:3100 -n argo-rollouts
# Open http://localhost:3100
```

---

## Destroy (Sessions 2, 3 & 4)

```bash
cd terraform/02-gitops && terraform destroy
```

---

## Cost Estimate (while running)

| Session | Main cost drivers | Approx/hr |
|---------|-----------------|-----------|
| 01-multicloud | 2x t3.micro + e2-micro + VPN tunnel | ~$0.15 |
| 02 / 03 / 04 | EKS cluster + 1–2x t3.medium nodes | ~$0.15–0.25 |

Destroy resources after each session to avoid ongoing charges.
