output "arn" {
  description = "ACM certificate ARN, for the alb.ingress.kubernetes.io/certificate-arn annotation."
  value       = aws_acm_certificate.this.arn
}

output "certificate_pem" {
  description = "Certificate in PEM format, e.g. to add to a client's trust store."
  value       = tls_self_signed_cert.this.cert_pem
}

output "not_after" {
  description = "Expiry time of the current certificate (RFC 3339)."
  value       = tls_self_signed_cert.this.validity_end_time
}
