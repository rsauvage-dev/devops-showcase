output "bastion_id" {
  value = google_compute_instance.bastion.id
}

output "bastion_private_ip" {
  value = google_compute_instance.bastion.network_interface[0].network_ip
}

output "bastion_public_ip" {
  value = google_compute_instance.bastion.network_interface[0].access_config[0].nat_ip
}

output "workers_private_ips" {
  value = google_compute_instance.workers[*].network_interface[0].network_ip
}