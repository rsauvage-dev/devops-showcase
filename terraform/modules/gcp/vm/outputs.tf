output "bastion_id" {
  value = google_compute_instance.bastion.id
}

output "bastion_private_ip" {
  value = google_compute_instance.bastion.network_interface.network_ip
}