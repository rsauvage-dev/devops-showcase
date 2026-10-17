# Définition de l'image des instances
data "aws_ami" "debian" {
  most_recent = true

  filter {
    name   = "name"
    values = ["debian-13-amd64-*"]
  }

  owners = ["136693071363"] # Amazon
}

# Définition de l'instance EC2 frontale
resource "aws_instance" "front_server" {
  ami           = data.aws_ami.debian.id
  instance_type = "t3.micro"

  key_name = "aws"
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


