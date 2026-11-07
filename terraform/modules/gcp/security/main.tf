resource "google_compute_firewall" "allow_ssh_to_bastion_from_home" {
  name    = "allow-ssh-to-bastion-from-home"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = [var.home_ip]
  destination_ranges = [var.bastion_private_ip]
}

resource "google_compute_firewall" "allow_wireguard_to_bastion_from_aws_bastion" {
  name    = "allow-wireguard-to-bastion-from-aws-bastion"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "udp"
    ports    = ["51820"]
  }

  source_ranges = [var.aws_bastion_ip]
  destination_ranges = [var.bastion_private_ip]
}

resource "google_compute_firewall" "allow_wireguard_to_bastion_from_azure_bastion" {
  name    = "allow-wireguard-to-bastion-from-azure-bastion"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "udp"
    ports    = ["51820"]
  }

  source_ranges = [var.azure_bastion_ip]
  destination_ranges = [var.bastion_private_ip]
}

resource "google_compute_firewall" "allow_all_to_everywhere_from_private" {
  name    = "allow-all-to-everywhere-from-private"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "all"
  }

  source_ranges = [var.private_subnet_cidr]
  destination_ranges = ["0.0.0.0/0"]
}

resource "google_compute_firewall" "allow_all_from_bastion_to_everywhere" {
  name    = "allow-all-from-bastion-to-everywhere"
  network = var.network_id

  direction = "EGRESS"

  allow {
    protocol = "all"
  }

  source_ranges = [var.bastion_private_ip]
  destination_ranges = ["0.0.0.0/0"]
}

resource "google_compute_firewall" "allow_all_from_aws_private_to_private" {
  name    = "allow-all-from-aws-private-to-private"
  network = var.network_id

  direction = "EGRESS"

  allow {
    protocol = "all"
  }

  source_ranges = [var.aws_private_subnet_cidr]
  destination_ranges = [var.private_subnet_cidr]
}
resource "google_compute_firewall" "allow_all_from_azure_private_to_private" {
  name    = "allow-all-from-azure-private-to-private"
  network = var.network_id

  direction = "EGRESS"

  allow {
    protocol = "all"
  }

  source_ranges = [var.azure_private_subnet_cidr]
  destination_ranges = [var.private_subnet_cidr]
}

locals {
  private_subnets = [var.private_subnet_cidr, var.aws_private_subnet_cidr, var.azure_private_subnet_cidr]
}

resource "google_compute_firewall" "allow-ssh-to-workers-from-bstn" {
  name    = "allow-ssh-to-workers-from-bstn"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = [var.bastion_private_ip]
  destination_ranges = local.private_subnets
}

resource "google_compute_firewall" "allow-10250-to-workers-from-private" {
  name    = "allow-10250-to-workers-from-private"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["10250"]
  }

  source_ranges = local.private_subnets
  destination_ranges = [var.private_subnet_cidr]
}

resource "google_compute_firewall" "allow-8472-to-workers-from-private" {
  name    = "allow-8472-to-workers-from-private"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "udp"
    ports    = ["8472"]
  }

  source_ranges = local.private_subnets
  destination_ranges = [var.private_subnet_cidr]
}

resource "google_compute_firewall" "allow-4240-to-workers-from-private" {
  name    = "allow-4240-to-workers-from-private"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["4240"]
  }

  source_ranges = local.private_subnets
  destination_ranges = [var.private_subnet_cidr]
}

resource "google_compute_firewall" "allow-4244-to-workers-from-private" {
  name    = "allow-4244-to-workers-from-private"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["4244"]
  }

  source_ranges = local.private_subnets
  destination_ranges = [var.private_subnet_cidr]
}

resource "google_compute_firewall" "allow-4245-to-workers-from-private" {
  name    = "allow-4245-to-workers-from-private"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "tcp"
    ports    = ["4245"]
  }

  source_ranges = local.private_subnets
  destination_ranges = [var.private_subnet_cidr]
}

resource "google_compute_firewall" "allow-all-to-workers-from-pods" {
  name    = "allow-all-to-workers-from-pods"
  network = var.network_id

  direction = "INGRESS"

  allow {
    protocol = "all"
  }

  source_ranges = ["1.0.1.0/24"]
  destination_ranges = [var.private_subnet_cidr]
}

resource "google_compute_firewall" "allow-all-from-workers-from-everywhere" {
  name    = "allow-all-from-workers-from-everywhere"
  network = var.network_id

  direction = "EGRESS"

  allow {
    protocol = "all"
  }

  source_ranges = [var.private_subnet_cidr]
  destination_ranges = ["0.0.0.0/0"]
}
