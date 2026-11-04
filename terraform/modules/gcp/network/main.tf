resource "google_compute_network" "main" {
  name = "main"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "private" {
  name = "private"
  ip_cidr_range = "10.0.0.64/28"
  network       = google_compute_network.main.id
}

resource "google_compute_subnetwork" "public" {
  name = "public"
  ip_cidr_range = "10.0.0.80/28"
  network       = google_compute_network.main.id
}