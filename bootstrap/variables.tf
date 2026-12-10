variable "role_name" {
  description = "Terraform role name"
  default     = "Terraform"
}

variable "trusted_user_name" {
  description = "IAM user allowed to assume the Terraform role"
  default     = "alexander"
}

variable "github_repository" {
  description = "GitHub repository (owner/name) whose workflows may assume the Terraform role"
  default     = "akokshar/test-task"
}
