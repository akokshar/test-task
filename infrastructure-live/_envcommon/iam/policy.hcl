terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_modules/iam/policy"
}

locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  name = format("%s_%s", local.name_prefix, basename(get_terragrunt_dir()))
}

inputs = {
  name = local.name
}
