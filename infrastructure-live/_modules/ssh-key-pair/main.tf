resource "tls_private_key" "this" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

locals {
  key = {
    private = tls_private_key.this.private_key_openssh
    public  = tls_private_key.this.public_key_openssh
  }
}

resource "aws_key_pair" "this" {
  key_name   = var.name
  public_key = local.key.public
}

resource "aws_secretsmanager_secret" "this" {
  name                    = var.name
  recovery_window_in_days = var.recovery_window_in_days
}

resource "aws_secretsmanager_secret_version" "this" {
  secret_id     = aws_secretsmanager_secret.this.id
  secret_string = jsonencode(local.key)
}
