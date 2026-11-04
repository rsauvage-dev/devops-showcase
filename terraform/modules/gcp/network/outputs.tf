output "network_id" {
  value = google_compute_network.main.id
}

output "private_subnet_id" {
  value = google_compute_subnetwork.private.id
}

output "private_subnet_cidr" {
  value = google_compute_subnetwork.private.ip_cidr_range
}

output "public_subnet_id" {
  value = google_compute_subnetwork.public.id
}

output "public_subnet_cidr" {
  value = google_compute_subnetwork.public.ip_cidr_range
}