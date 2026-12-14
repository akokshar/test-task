terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_modules/certificate/self-signed"
}

include "root" {
  path = find_in_parent_folders("root.hcl")
}

inputs = {
  name = basename(get_terragrunt_dir())
  dns_names = [
    "hiringlab.test",
    "*.hiringlab.test"
  ]
}
