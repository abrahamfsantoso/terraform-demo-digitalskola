output "instance_public_ip" {
  description = "Public IP of the AWS EC2 instance"
  value       = aws_instance.vm.public_ip
}

output "instance_private_ip" {
  description = "Private IP of the AWS EC2 instance (use this to ping over VPN)"
  value       = aws_instance.vm.private_ip
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.vm.id
}

output "ssh_command" {
  description = "SSH into the AWS instance"
  value       = "ssh -i ~/.ssh/multicloud-demo ubuntu@${aws_instance.vm.public_ip}"
}

output "ssm_command" {
  description = "Connect via SSM Session Manager (no SSH needed)"
  value       = "aws ssm start-session --target ${aws_instance.vm.id} --region ${var.aws_region}"
}

output "ping_from_here" {
  description = "Run this on the GCP VM to reach AWS (private IP over VPN)"
  value       = "ping ${aws_instance.vm.private_ip}"
}

output "vpn_tunnel1_address" {
  description = "AWS VPN tunnel outside IP — use as aws_tunnel_ip in GCP step 2"
  value       = var.gcp_vpn_ip != "" ? aws_vpn_connection.to_gcp[0].tunnel1_address : "run step 1 (gcp apply) first"
}

output "vpn_tunnel1_preshared_key" {
  description = "Pre-shared key — use as preshared_key in GCP step 2"
  value       = var.gcp_vpn_ip != "" ? aws_vpn_connection.to_gcp[0].tunnel1_preshared_key : ""
  sensitive   = true
}
