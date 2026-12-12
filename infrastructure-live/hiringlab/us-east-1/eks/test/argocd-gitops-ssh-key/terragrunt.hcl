terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_modules/ssh-key-pair"
}

include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

locals {
  name = basename(get_terragrunt_dir())
}

inputs = {
  name = format("%s-%s", include.root.locals.name_prefix, local.name)
}
