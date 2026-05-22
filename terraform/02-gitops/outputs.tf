output "cluster_name" {
  description = "EKS cluster name"
  value       = aws_eks_cluster.main.name
}

output "kubeconfig_command" {
  description = "Configure kubectl to connect to the cluster"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${aws_eks_cluster.main.name}"
}

output "argocd_url_command" {
  description = "Get ArgoCD LoadBalancer URL (wait ~2 min after apply)"
  value       = "kubectl get svc argocd-server -n argocd -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}

output "argocd_password_command" {
  description = "Get initial ArgoCD admin password"
  value       = "kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath='{.data.password}' | base64 -d"
}

output "watch_pods" {
  description = "Watch guestbook pods (self-healing + autoscaling demo)"
  value       = "kubectl get pods -n guestbook -w"
}

output "app_url_command" {
  description = "Get guestbook app LoadBalancer URL"
  value       = "kubectl get svc guestbook-ui -n guestbook -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}

output "hpa_demo_load_command" {
  description = "Run load generator to trigger HPA scale-up"
  value       = "kubectl run load-generator --image=busybox:1.28 --restart=Never -it --rm -- /bin/sh -c 'while true; do wget -q -O- http://php-apache.hpa-demo.svc.cluster.local; done'"
}

output "watch_hpa_demo" {
  description = "Watch HPA scale pods up/down"
  value       = "kubectl get hpa php-apache -n hpa-demo -w"
}

output "canary_demo_url_command" {
  description = "Get canary demo app URL"
  value       = "kubectl get svc canary-demo -n canary-demo -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}

output "canary_status_command" {
  description = "Watch canary rollout live"
  value       = "kubectl argo rollouts get rollout canary-demo -n canary-demo --watch"
}

output "canary_update_command" {
  description = "Trigger canary release (switch stable→blue to green)"
  value       = "kubectl argo rollouts set image canary-demo rollouts-demo=argoproj/rollouts-demo:green -n canary-demo"
}

output "canary_promote_command" {
  description = "Manually promote canary to next step"
  value       = "kubectl argo rollouts promote canary-demo -n canary-demo"
}

output "argo_rollouts_dashboard" {
  description = "Port-forward Argo Rollouts dashboard (open localhost:3100)"
  value       = "kubectl port-forward svc/argo-rollouts-dashboard 3100:3100 -n argo-rollouts"
}
