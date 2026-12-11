variable "tags" {
  type = map(string)
  default = {}
}

variable "name" {
  description = "IAM role name"
  type = string
}

variable "description" {
  description = "IAM role description"
  type = string
  default = ""
}

variable "assume_role_policy" {
  description = "The trust relationship policy document (JSON string)."
  type = string
}

variable "policy" {
  description = "The policy document (JSON string)."
  type = string
  default = ""
}

variable "policy_arns" {
  description = "List of IAM policy ARNs to attach to the role"
  type        = list(string)
  default     = []
}
