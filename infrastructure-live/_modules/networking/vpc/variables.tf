variable "tags" {
  type = map(string)
}

variable "cidr_block" {
  description = "IPv4 CIDR block for the VPC"
}

variable "public_subnets" {
  type = map(object({
    cidr = string
    az   = number
  }))
  default = {}
}

variable "private_subnets" {
  type = map(object({
    cidr = string
    az   = number
  }))
  default = {}
}
