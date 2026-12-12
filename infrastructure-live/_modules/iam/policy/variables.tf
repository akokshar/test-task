variable "tags" {
  type = map(string)
  default = {}
}

variable "name" {
  description = "Name of the IAM policy"
  type        = string
}

variable "description" {
  description = "Description of the IAM policy"
  type        = string
  default     = ""
}

variable "policy" {
  description = "The policy document (JSON string)"
  type        = string
}
