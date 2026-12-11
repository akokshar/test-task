variable "role_name" {
  description = "Terraform role name"
  default     = "Terraform"
}

variable "trusted_user_name" {
  description = "IAM user allowed to assume the Terraform role"
  default     = "alexander"
}

variable "infra_github_oidc_sub_prefix" {
  description = <<-EOT
    Prefix of the GitHub OIDC `sub` claim for workflows allowed to assume the Terraform role.
    See `gh api repos/<owner>/<repo>/actions/oidc/customization/sub --jq .sub_claim_prefix`.
  EOT
  default     = "repo:akokshar@15922455/test-task@1491155316"
}

variable "builder_role_name" {
  description = "Image builder role name"
  default     = "ConrainerImageBuilder"
}

variable "builder_github_oidc_sub_prefix" {
  default     = "repo:akokshar@15922455/test-task-service@1492945111"
}
