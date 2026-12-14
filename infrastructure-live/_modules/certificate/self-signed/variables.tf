variable "dns_names" {
  description = "Hostnames the certificate is valid for; wildcards allowed (e.g. \"*.hiringlab.test\"). The first one is used as the subject CN."
  type        = list(string)

  validation {
    condition     = length(var.dns_names) > 0
    error_message = "dns_names must contain at least one hostname."
  }
}

variable "organization" {
  description = "Subject organization (O) of the certificate."
  type        = string
  default     = "lab"
}

variable "validity_period_hours" {
  description = "How long the certificate is valid, in hours."
  type        = number
  default     = 8760 # 1 year
}

variable "early_renewal_hours" {
  description = "Regenerate the certificate on any Terraform run within this many hours of expiry."
  type        = number
  default     = 720 # 30 days
}
