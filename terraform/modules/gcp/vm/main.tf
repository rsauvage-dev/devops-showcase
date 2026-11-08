resource "google_compute_instance" "bastion" {
  name = "gcp-bastion"
  machine_type = "e2-small"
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

  metadata = {
    ssh-keys = "admin:${var.public_key}"
  }

  labels = {
    name = "gcp-bastion"
    role = "bastion"
    subnet = "public"
  }

  tags = ["public"]
}

resource "google_compute_instance" "workers" {
  count = 3

  name = "gcp-worker-${count.index}"
  machine_type = "e2-small"

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-13"
      size = 16
    }
  }

  network_interface {
    subnetwork = var.private_subnet_id
  }

  labels = {
    name = "gcp-worker-${count.index}"
    role = "worker"
    subnet = "private"
  }

  metadata = {
    ssh-keys = "admin:${var.public_key}"
  }

  tags = ["private"]
}