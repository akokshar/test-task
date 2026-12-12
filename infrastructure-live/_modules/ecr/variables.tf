variable "account_id" {
  type = string
}

variable "ecrs" {
  description = "Map or objects describing ECR"
  type = map(object({
    image_tag_mutability = optional(string, "MUTABLE")
    # scan_on_push         = optional(bool, true)
  }))
}
