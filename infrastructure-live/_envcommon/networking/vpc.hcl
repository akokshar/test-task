terraform {
  source = "${local.source_base_url}?version=${local.source_version}"
}

locals {
  source_base_url = "tfr:///terraform-aws-modules/vpc/aws"
  source_version  = "6.9.0"

  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl"))
  aws_region  = local.region_vars.locals.aws_region

  environment_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  environment_name = local.environment_vars.locals.environment_name
  environment_tags = local.environment_vars.locals.tags
}

inputs = {
  name = format("%s-%s", local.name_prefix, local.environment_name)
  azs  = ["${local.aws_region}a", "${local.aws_region}b"]

  public_subnet_tags = {
    "PublicSubnet"           = "true",
    "kubernetes.io/role/elb" = "1"
  }
  private_subnet_tags = {
    "PrivateSubnet"                   = "true",
    "kubernetes.io/role/internal-elb" = "1"
  }

  enable_nat_gateway = true
  #single_nat_gateway     = true
  one_nat_gateway_per_az = true

  enable_dns_hostnames    = true
  enable_dns_support      = true
  map_public_ip_on_launch = true

  default_security_group_egress = [
    {
      cidr_blocks = "0.0.0.0/0"
    }
  ]
  default_security_group_ingress = [
    {
      self = "true"
    }
  ]

  tags = local.environment_tags
}
