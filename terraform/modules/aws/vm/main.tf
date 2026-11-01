data "aws_ami" "debian" {
  most_recent = true

  filter {
    name   = "name"
    values = ["debian-13-amd64-*"]
  }

  owners = ["136693071363"] # Amazon
}

resource "aws_network_interface" "bastion" {
  subnet_id = var.public_subnet_id
}


resource "aws_instance" "bastion" {
  ami           = data.aws_ami.debian.id
  instance_type = "t3.micro"

  key_name = var.key_pair_name
  subnet_id = var.public_subnet_id
  associate_public_ip_address = true
  source_dest_check = false

  primary_network_interface {
    network_interface_id = aws_network_interface.bastion.id
  }

  tags = {
    Name = "bastion"
    Role = "bastion"
    Subnet = "public"
  }
}

resource "aws_network_interface" "control_plane" {
  subnet_id = var.private_subnet_id
}

resource "aws_instance" "control_plane" {
  ami           = data.aws_ami.debian.id
  instance_type = "c7i-flex.large"

  root_block_device {
    volume_size = 32
    volume_type = "gp3"
  }

  key_name = var.key_pair_name
  subnet_id = var.private_subnet_id

  primary_network_interface {
    network_interface_id = aws_network_interface.control_plane.id
  }

  tags = {
    Name = "control-plane"
    Role = "control-plane"
    Subnet = "private"
  }
}

resource "aws_network_interface" "workers" {
  count = 2
  subnet_id = var.private_subnet_id
}

resource "aws_instance" "workers" {
  count = 2

  ami = data.aws_ami.debian.id
  instance_type = "t3.micro"

  root_block_device {
    volume_size = 16
    volume_type = "gp3"
  }

  key_name = var.key_pair_name
  subnet_id = var.private_subnet_id

  primary_network_interface {
    network_interface_id = aws_network_interface.workers[count.index].id
  }

  tags = {
    Name = "worker-${count.index}"
    Role = "worker"
    Subnet = "private"
  }
}
