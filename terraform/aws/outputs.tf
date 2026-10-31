output "bastion_ip" {
  value = aws_instance.bastion.public_ip
}

output "control_plane_ip" {
  value = aws_instance.control_plane.private_ip
}

output "workers_ips" {
  value = aws_instance.workers.*.private_ip
}