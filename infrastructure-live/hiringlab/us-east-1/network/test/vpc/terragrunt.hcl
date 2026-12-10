include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "envcommon" {
  path   = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/networking/vpc.hcl"
  expose = true
}

inputs = {
  cidr            = "172.20.0.0/16"
  public_subnets  = [
    "172.20.0.0/24",
    "172.20.1.0/24",
  ]
  private_subnets = [
    "172.20.32.0/20",
    "172.20.48.0/20",
  ]
  single_nat_gateway     = true
  one_nat_gateway_per_az = false
}
