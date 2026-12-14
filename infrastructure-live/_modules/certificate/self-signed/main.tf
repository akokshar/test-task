resource "tls_private_key" "this" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

resource "tls_self_signed_cert" "this" {
  private_key_pem = tls_private_key.this.private_key_pem

  subject {
    common_name  = var.dns_names[0]
    organization = var.organization
  }

  dns_names = var.dns_names

  validity_period_hours = var.validity_period_hours
  # Once inside this window, the next plan/apply generates a new certificate,
  # which is re-imported into the same ACM certificate (the ARN does not change).
  early_renewal_hours = var.early_renewal_hours

  allowed_uses = [
    "digital_signature",
    "key_encipherment",
    "server_auth",
  ]
}

# Imported certificate: ACM does not renew it; renewal happens through the
# tls_self_signed_cert above on a Terraform run.
resource "aws_acm_certificate" "this" {
  private_key      = tls_private_key.this.private_key_pem
  certificate_body = tls_self_signed_cert.this.cert_pem

  lifecycle {
    create_before_destroy = true
  }
}
