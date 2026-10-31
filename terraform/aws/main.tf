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

resource aws_key_pair "key_pair" {
  key_name = "main_key"
  public_key = var.public_key
}

