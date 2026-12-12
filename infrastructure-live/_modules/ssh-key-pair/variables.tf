variable "name" {
  description = "Name of ssh key-pair"
  type        = string
}

variable "recovery_window_in_days" {
  type    = number
  default = 0
}
