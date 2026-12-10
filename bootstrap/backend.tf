terraform {
  backend "s3" {
    bucket  = "lab-hiringlab-us-east-1-terraform-state"
    key     = "bootstrap/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
}
