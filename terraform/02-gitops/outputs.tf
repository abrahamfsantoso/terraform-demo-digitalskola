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

output "watch_hpa" {
  description = "Watch HPA scale up/down during load test"
  value       = "kubectl get hpa -n guestbook -w"
}

output "app_url_command" {
  description = "Get guestbook app LoadBalancer URL"
  value       = "kubectl get svc guestbook-ui -n guestbook -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'"
}
