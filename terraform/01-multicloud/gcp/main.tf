terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
  zone    = var.gcp_zone
}

resource "google_compute_network" "main" {
  name                    = "${var.project_name}-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "main" {
  name          = "${var.project_name}-subnet"
  ip_cidr_range = "10.1.0.0/24"
  region        = var.gcp_region
  network       = google_compute_network.main.id
}

resource "google_compute_firewall" "allow_ssh" {
  name    = "${var.project_name}-allow-ssh"
  network = google_compute_network.main.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = [var.project_name]
}

resource "google_compute_firewall" "allow_icmp" {
  name    = "${var.project_name}-allow-icmp"
  network = google_compute_network.main.name

  allow {
    protocol = "icmp"
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = [var.project_name]
}

# ── VPN to AWS ───────────────────────────────────────────────────────────────
# Step 1: always created — outputs vpn_gateway_ip for AWS to use
resource "google_compute_address" "vpn" {
  name   = "${var.project_name}-vpn-ip"
  region = var.gcp_region
}

resource "google_compute_vpn_gateway" "main" {
  name    = "${var.project_name}-vpn-gw"
  network = google_compute_network.main.id
  region  = var.gcp_region
}

resource "google_compute_forwarding_rule" "vpn_esp" {
  name        = "${var.project_name}-vpn-esp"
  region      = var.gcp_region
  ip_protocol = "ESP"
  ip_address  = google_compute_address.vpn.address
  target      = google_compute_vpn_gateway.main.id
}

resource "google_compute_forwarding_rule" "vpn_udp500" {
  name        = "${var.project_name}-vpn-udp500"
  region      = var.gcp_region
  ip_protocol = "UDP"
  port_range  = "500"
  ip_address  = google_compute_address.vpn.address
  target      = google_compute_vpn_gateway.main.id
}

resource "google_compute_forwarding_rule" "vpn_udp4500" {
  name        = "${var.project_name}-vpn-udp4500"
  region      = var.gcp_region
  ip_protocol = "UDP"
  port_range  = "4500"
  ip_address  = google_compute_address.vpn.address
  target      = google_compute_vpn_gateway.main.id
}

# Step 2: created after AWS apply provides tunnel IP and pre-shared key
resource "google_compute_vpn_tunnel" "to_aws" {
  count         = var.aws_tunnel_ip != "" ? 1 : 0
  name          = "${var.project_name}-tunnel-to-aws"
  region        = var.gcp_region
  peer_ip       = var.aws_tunnel_ip
  shared_secret = var.preshared_key

  target_vpn_gateway      = google_compute_vpn_gateway.main.id
  ike_version             = 2
  local_traffic_selector  = ["0.0.0.0/0"]
  remote_traffic_selector = ["0.0.0.0/0"]

  depends_on = [
    google_compute_forwarding_rule.vpn_esp,
    google_compute_forwarding_rule.vpn_udp500,
    google_compute_forwarding_rule.vpn_udp4500,
  ]
}

resource "google_compute_route" "to_aws" {
  count               = var.aws_tunnel_ip != "" ? 1 : 0
  name                = "${var.project_name}-route-to-aws"
  network             = google_compute_network.main.name
  dest_range          = "10.0.0.0/16"
  priority            = 1000
  next_hop_vpn_tunnel = google_compute_vpn_tunnel.to_aws[0].id
}

# ── Compute Instance ──────────────────────────────────────────────────────────
resource "google_compute_instance" "vm" {
  name         = "${var.project_name}-vm"
  machine_type = var.machine_type
  zone         = var.gcp_zone

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  network_interface {
    network    = google_compute_network.main.id
    subnetwork = google_compute_subnetwork.main.id

    access_config {
      # Assigns an ephemeral public IP
    }
  }

  tags = [var.project_name]

  metadata = {
    enable-oslogin = "TRUE"
  }
}
