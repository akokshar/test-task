locals {
  environment_name = basename(get_terragrunt_dir())
  tags = {
    environment = local.environment_name
  }
}
