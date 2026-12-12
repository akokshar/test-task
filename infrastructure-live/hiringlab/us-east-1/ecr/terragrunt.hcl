include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_modules/ecr"
}

inputs = {
  ecrs = {
    "test-task-service" = {}
  }
}
