output "instance_public_ip" {
  description = "Public IP of the GCP Compute Engine instance"
  value       = google_compute_instance.vm.network_interface[0].access_config[0].nat_ip
}

output "instance_private_ip" {
  description = "Private IP of the GCP VM (use this to ping over VPN)"
  value       = google_compute_instance.vm.network_interface[0].network_ip
}

output "instance_name" {
  description = "GCP instance name"
  value       = google_compute_instance.vm.name
}

output "vpn_gateway_ip" {
  description = "GCP VPN gateway public IP — use as gcp_vpn_ip in AWS step 1"
  value       = google_compute_address.vpn.address
}

output "ssh_command" {
  description = "SSH into this instance via gcloud"
  value       = "gcloud compute ssh ${google_compute_instance.vm.name} --zone=${var.gcp_zone} --project=${var.gcp_project_id}"
}

output "ping_from_here" {
  description = "Run this on the AWS EC2 instance to reach GCP (private IP over VPN)"
  value       = "ping ${google_compute_instance.vm.network_interface[0].network_ip}"
}
