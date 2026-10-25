terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.66.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
}

# Définition du VPC
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/27"
  tags = {
    Name = "Main VPC"
  }
}

# Définition du subnet public dans le VPC
resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.0.16/28"

  tags = {
    Name = "Public Subnet"
  }
}

# Définition du subnet private dans le VPC
resource "aws_subnet" "private" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.0.0/28"

  tags = {
    Name = "Private Subnet"
  }
}

# Définition de la route table publique
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "Public Route Table"
  }
}

# Définition de la route table private
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "Private Route Table"
  }
}

# Association route table public au sous réseau public
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Association route table private au sous réseau private
resource "aws_route_table_association" "private" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

# Définition de la gateway internet
resource "aws_internet_gateway" "gateway" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "Internet Gateway"
  }
}

# Définition sur la route table public d'une route envoyant tout le trafic exterieur vers internet gateway
resource "aws_route" "public_route_to_internet_gateway" {
  route_table_id            = aws_route_table.public.id
  destination_cidr_block    = "0.0.0.0/0"
  gateway_id = aws_internet_gateway.gateway.id
}

# Définition sur la route table private d'une route envoyant tout le trafic exterieur vers l'instance publique
resource "aws_route" "private_route_to_internet" {
  route_table_id            = aws_route_table.private.id
  destination_cidr_block    = "0.0.0.0/0"
  network_interface_id = aws_instance.front_server.primary_network_interface_id
}

# Définition du security groupe public
resource "aws_security_group" "public" {
  name        = "Public Security Group"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "Public Security Group"
  }
}

# Définition de la rule autorisant SSH depuis home sur le security group public
resource "aws_vpc_security_group_ingress_rule" "ssh_from_home" {
  security_group_id = aws_security_group.public.id
  cidr_ipv4         = "2.13.134.243/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

# Définition de la rule autorisant tout depuis le sous réseau privé sur le security group public
resource "aws_vpc_security_group_ingress_rule" "nat_from_private" {
  security_group_id = aws_security_group.public.id
  cidr_ipv4         = aws_subnet.private.cidr_block
  ip_protocol       = -1
}

# Définition de la rule autorisant tout vers l'exterieur sur le security group public
resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.public.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Définition du groupe de sécurité private
resource "aws_security_group" "private" {
  name        = "Private Security Group"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "Private Security Group"
  }
}

# Définition de la rule autorisant SSH depuis le sous réseau public sur le security group privé
resource "aws_vpc_security_group_ingress_rule" "ssh_from_public" {
  security_group_id = aws_security_group.private.id
  cidr_ipv4         = aws_subnet.public.cidr_block
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

# Définition de la rule autorisant tout depuis le sous réseau private vers lui-même
resource "aws_vpc_security_group_ingress_rule" "self" {
  security_group_id            = aws_security_group.private.id
  referenced_security_group_id = aws_security_group.private.id

  ip_protocol = "-1"
}

# Définition de la rule autorisant tout vers le sous réseau private depuis lui-même
resource "aws_vpc_security_group_egress_rule" "self" {
  security_group_id            = aws_security_group.private.id
  referenced_security_group_id = aws_security_group.private.id

  ip_protocol = "-1"
}

# Définition de la rule autorisant 6443 (kubernetes api server) depuis le sous réseau private sur le security group privé
#resource "aws_vpc_security_group_ingress_rule" "port_6443_from_private" {
#  security_group_id = aws_security_group.private.id
#  cidr_ipv4         = aws_subnet.private.cidr_block
#  from_port         = 6443
#  to_port           = 6643
#  ip_protocol       = "tcp"
#}

# Définition de la rule autorisant 10250 (kubelet port) depuis le sous réseau private sur le security group privé
#resource "aws_vpc_security_group_ingress_rule" "port_10250_from_private" {
#  security_group_id = aws_security_group.private.id
#  cidr_ipv4         = aws_subnet.private.cidr_block
#  from_port         = 10250
#  to_port           = 10250
#  ip_protocol       = "tcp"
#}

# Définition de la rule autorisant tout vers l'exterieur sur le security group privé
resource "aws_vpc_security_group_egress_rule" "all_private_temp" {
  security_group_id = aws_security_group.private.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Définition de l'image des instances
data "aws_ami" "debian" {
  most_recent = true

  filter {
    name   = "name"
    values = ["debian-13-amd64-*"]
  }

  owners = ["136693071363"] # Amazon
}

resource aws_key_pair "key_pair" {
  key_name = "main_key"
  public_key = var.public_key
}

# Définition de l'instance EC2 frontale
resource "aws_instance" "front_server" {
  ami           = data.aws_ami.debian.id
  instance_type = "t3.micro"

  key_name = aws_key_pair.key_pair.key_name
  subnet_id = aws_subnet.public.id
  associate_public_ip_address = true
  source_dest_check = false

  vpc_security_group_ids = [
    aws_security_group.public.id
  ]

  tags = {
    Name = "front"
    Role = "front"
    Subnet = "public"
  }
}

# Définition de l'instance EC2 de CICD
resource "aws_instance" "cicd_server" {
  ami           = data.aws_ami.debian.id
  instance_type = "c7i-flex.large"

  root_block_device {
    volume_size = 32
    volume_type = "gp3"
  }

  key_name = "aws"
  subnet_id = aws_subnet.private.id

  vpc_security_group_ids = [
    aws_security_group.private.id
  ]

  tags = {
    Name = "cicd"
    Role = "cicd"
    Subnet = "private"
  }
}

# Définition des instances EC2 applicatives
resource "aws_instance" "app_servers" {
  count = 2

  ami           = data.aws_ami.debian.id
  instance_type = "t3.micro"

  root_block_device {
    volume_size = 16
    volume_type = "gp3"
  }

  key_name = "aws"
  subnet_id = aws_subnet.private.id

  vpc_security_group_ids = [
    aws_security_group.private.id
  ]

  tags = {
    Name = "app-${count.index}"
    Role = "app"
    Subnet = "private"
  }
}

output "front_server_ip" {
    value = aws_instance.front_server.public_ip
}

output "cicd_server_ip" {
    value = aws_instance.cicd_server.private_ip
}

output "app_servers_ips" {
    value = aws_instance.app_servers.*.private_ip
}
