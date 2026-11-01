output "bastion_network_interface_id" {
  value = aws_network_interface.bastion.id
}

output "bastion_private_ip" {
  value = aws_network_interface.bastion.private_ip
}

output "bastion_public_ip" {
  value = aws_instance.bastion.public_ip
}

output "control_plane_network_interface_id" {
  value = aws_network_interface.control_plane.id
}

output "workers_network_interface_id" {
  value = aws_network_interface.workers.*.id
}

output "control_plane_private_ip" {
  value = aws_instance.control_plane.private_ip
}

output "workers_private_ips" {
  value = aws_instance.workers.*.private_ip
}

