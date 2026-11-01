resource aws_key_pair "main" {
  key_name = "main"
  public_key = var.public_key
}

