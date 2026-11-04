resource "google_compute_instance" "bastion" {
  name = "bastion"
  machine_type = "e2-micro"
  can_ip_forward = true

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-13"
    }
  }

  network_interface {
    subnetwork = var.public_subnet_id

    access_config {}
  }

  labels = {
    Name = "bastion"
    Role = "bastion"
    Subnet = "public"
  }

  tags = ["public"]
}

resource "google_compute_instance" "worker" {
  name = "worker"
  machine_type = "e2-micro"

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-13"
    }
  }

  network_interface {
    subnetwork = var.private_subnet_id
  }

  labels = {
    Name = "worker-0"
    Role = "worker"
    Subnet = "private"
  }

  tags = ["private"]
}