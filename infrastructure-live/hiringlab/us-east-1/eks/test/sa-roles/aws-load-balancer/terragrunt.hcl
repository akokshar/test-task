include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "envcommon" {
  path           = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/eks/sa-role.hcl"
}

include "policy" {
  path = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/eks/policy-aws-load-balancer.hcl"
}

inputs = {}
