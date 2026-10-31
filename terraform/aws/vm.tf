# Définition de l'image des instances
data "aws_ami" "debian" {
  most_recent = true

  filter {
    name   = "name"
    values = ["debian-13-amd64-*"]
  }

  owners = ["136693071363"] # Amazon
}

# Définition de l'instance EC2 bastion
resource "aws_instance" "bastion" {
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
    Name = "bastion"
    Role = "bastion"
    Subnet = "public"
  }
}

# Définition de l'instance EC2 de control plane
resource "aws_instance" "control_plane" {
  ami           = data.aws_ami.debian.id
  instance_type = "c7i-flex.large"

  root_block_device {
    volume_size = 32
    volume_type = "gp3"
  }

  key_name = aws_key_pair.key_pair.key_name
  subnet_id = aws_subnet.private.id

  vpc_security_group_ids = [
    aws_security_group.private.id
  ]

  tags = {
    Name = "control-plane"
    Role = "control-plane"
    Subnet = "private"
  }
}

# Définition des instances EC2 workers
resource "aws_instance" "workers" {
  count = 2

  ami           = data.aws_ami.debian.id
  instance_type = "t3.micro"

  root_block_device {
    volume_size = 16
    volume_type = "gp3"
  }

  key_name = aws_key_pair.key_pair.key_name
  subnet_id = aws_subnet.private.id

  vpc_security_group_ids = [
    aws_security_group.private.id
  ]

  tags = {
    Name = "worker-${count.index}"
    Role = "worker"
    Subnet = "private"
  }
}