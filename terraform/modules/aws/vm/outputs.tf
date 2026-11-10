output "bastion_network_interface_id" {
  value = aws_instance.bastion.primary_network_interface_id
}

output "bastion_private_ip" {
  value = aws_instance.bastion.private_ip
}

output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "control_plane_network_interface_id" {
  value = aws_instance.control_plane.primary_network_interface_id
}

output "workers_network_interface_ids" {
  value = aws_instance.workers[*].primary_network_interface_id
}

output "control_plane_private_ip" {
  value = aws_instance.control_plane.private_ip
}

output "workers_private_ips" {
  value = aws_instance.workers[*].private_ip
}

