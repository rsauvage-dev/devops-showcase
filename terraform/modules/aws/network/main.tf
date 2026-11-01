resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/27"
  tags = {
    Name = "Main VPC"
  }
}

resource "aws_subnet" "public" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.0.16/28"
}

resource "aws_subnet" "private" {
  vpc_id     = aws_vpc.main.id
  cidr_block = "10.0.0.0/28"
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
}