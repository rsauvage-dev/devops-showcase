######## VPC ############
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/27"
  tags = {
    Name = "Main VPC"
  }
}

######## Subnets ############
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

######## Internet gateway ############
# Définition de la gateway internet
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "Internet Gateway"
  }
}

######## Routes ############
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
resource "aws_route_table_association" "public_subnet" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Association route table private au sous réseau private
resource "aws_route_table_association" "private_subnet" {
  subnet_id      = aws_subnet.private.id
  route_table_id = aws_route_table.private.id
}

# Définition sur la route table public d'une route envoyant tout le trafic exterieur vers internet gateway
resource "aws_route" "route_all_to_gateway_from_public" {
  route_table_id            = aws_route_table.public.id
  destination_cidr_block    = "0.0.0.0/0"
  gateway_id = aws_internet_gateway.main.id
}

# Définition sur la table private d'une route envoyant tout le trafic exterieur vers le bastion
resource "aws_route" "route_all_to_bastion_from_private" {
  route_table_id            = aws_route_table.private.id
  destination_cidr_block    = "0.0.0.0/0"
  network_interface_id = aws_instance.bastion.primary_network_interface_id
}

######## Security groups ############
# Définition du security groupe public
resource "aws_security_group" "public" {
  name        = "Public Security Group"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "Public Security Group"
  }
}

# Définition de la rule autorisant SSH depuis home vers le bastion
resource "aws_vpc_security_group_ingress_rule" "allow_ssh_from_home_to_bastion" {
  security_group_id = aws_security_group.public.id
  cidr_ipv4         = "${var.home_ip}/32"
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

# Définition de la rule autorisant tout depuis le sous réseau privé vers le public
resource "aws_vpc_security_group_ingress_rule" "allow_all_from_private_to_public" {
  security_group_id = aws_security_group.public.id
  cidr_ipv4         = aws_subnet.private.cidr_block
  ip_protocol       = -1
}

# Définition de la rule autorisant tout depuis le bastion vers l'internet
resource "aws_vpc_security_group_egress_rule" "allow_all_to_internet_from_public" {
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
resource "aws_vpc_security_group_ingress_rule" "allow_ssh_from_bastion_to_private" {
  security_group_id = aws_security_group.private.id
  cidr_ipv4         = aws_subnet.public.cidr_block
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
}

# Définition de la rule autorisant tout depuis le sous réseau private vers lui-même
resource "aws_vpc_security_group_ingress_rule" "allow_all_from_private_to_private" {
  security_group_id            = aws_security_group.private.id
  referenced_security_group_id = aws_security_group.private.id

  ip_protocol = "-1"
}

# Définition de la rule autorisant tout vers le sous réseau private depuis lui-même
resource "aws_vpc_security_group_egress_rule" "allow_all_to_private_from_private" {
  security_group_id            = aws_security_group.private.id
  referenced_security_group_id = aws_security_group.private.id

  ip_protocol = "-1"
}

# Définition de la rule autorisant tout vers l'exterieur sur le security group privé
resource "aws_vpc_security_group_egress_rule" "allow_all_to_internet_from_private" {
  security_group_id = aws_security_group.private.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
