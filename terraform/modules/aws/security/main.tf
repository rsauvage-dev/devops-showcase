resource "aws_security_group" "bastion" {
  name = "bastion-security-group"
  vpc_id = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_to_bastion_from_home" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = "${var.home_ip}/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_wireguard_to_bastion_from_azure_bastion_ip" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = "${var.azure_bastion_ip}/32"
  from_port         = 51820
  to_port           = 51820
  ip_protocol       = "udp"
}
resource "aws_vpc_security_group_ingress_rule" "allow_wireguard_to_bastion_from_gcp_bastion_ip" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = "${var.gcp_bastion_ip}/32"
  from_port         = 51820
  to_port           = 51820
  ip_protocol       = "udp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_all_to_bastion_from_private" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = var.private_subnet_cidr_block
  ip_protocol       = -1
}

resource "aws_vpc_security_group_ingress_rule" "allow_all_to_bastion_from_azure_private" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = var.azure_private_subnet_cidr
  ip_protocol       = -1
}
resource "aws_vpc_security_group_ingress_rule" "allow_all_to_bastion_from_gcp_private" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = var.gcp_private_subnet_cidr
  ip_protocol       = -1
}

resource "aws_vpc_security_group_egress_rule" "allow_all_from_bastion_to_everywhere" {
  security_group_id = aws_security_group.bastion.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_network_interface_sg_attachment" "bastion" {
  security_group_id = aws_security_group.bastion.id
  network_interface_id = var.bastion_network_interface_id
}

resource "aws_security_group" "control_plane" {
  name = "control-plane-security-group"
  vpc_id = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_to_control_plane_from_bastion" {
  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = "${var.bastion_private_ip}/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_10250_to_control_plane_from_private" {
  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = var.private_subnet_cidr_block
  from_port         = 10250
  to_port           = 10250
  ip_protocol       = "tcp"
}

locals {
  private_subnets = toset([var.private_subnet_cidr_block, var.azure_private_subnet_cidr, var.gcp_private_subnet_cidr])
}

resource "aws_vpc_security_group_ingress_rule" "allow_udp_8472_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = 8472
  to_port           = 8472
  ip_protocol       = "udp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_6443_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = 6443
  to_port           = 6443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_4240_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = 4240
  to_port           = 4240
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_4244_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = 4244
  to_port           = 4244
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_4245_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = 4245
  to_port           = 4245
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_2379_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = 2379
  to_port           = 2379
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_2380_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = 2380
  to_port           = 2380
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_icmp_to_control_plane_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = each.key
  from_port         = -1
  to_port           = -1
  ip_protocol       = "icmp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_all_to_control_plane_from_pods_cidr" {
  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = "10.0.1.0/24"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_from_control_plane_to_everywhere" {
  security_group_id = aws_security_group.control_plane.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_network_interface_sg_attachment" "control_plane" {
  security_group_id = aws_security_group.control_plane.id
  network_interface_id = var.control_plane_network_interface_id
}

resource "aws_security_group" "workers" {
  name = "workers-security-group"
  vpc_id = var.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "allow_ssh_to_workers_from_bastion" {
  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = "${var.bastion_private_ip}/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_10250_to_workers_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = each.key
  from_port         = 10250
  to_port           = 10250
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_udp_8472_to_workers_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = each.key
  from_port         = 8472
  to_port           = 8472
  ip_protocol       = "udp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_4240_to_workers_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = each.key
  from_port         = 4240
  to_port           = 4240
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_4244_to_workers_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = each.key
  from_port         = 4244
  to_port           = 4244
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_tcp_4245_to_workers_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = each.key
  from_port         = 4245
  to_port           = 4245
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_icmp_to_workers_from_private" {
  for_each = local.private_subnets

  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = each.key
  from_port         = -1
  to_port           = -1
  ip_protocol       = "icmp"
}

resource "aws_vpc_security_group_ingress_rule" "allow_all_to_workers_from_pods_cidr" {
  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = "10.0.1.0/24"
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "allow_all_from_workers_to_everywhere" {
  security_group_id = aws_security_group.workers.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_network_interface_sg_attachment" "workers" {
  count = 2

  security_group_id = aws_security_group.workers.id
  network_interface_id = var.workers_network_interface_ids[count.index]
}