include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "k8s_manifests" {
  path = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/database/postgres.hcl"
}

inputs = {
  backup_retention_period = 7
}
