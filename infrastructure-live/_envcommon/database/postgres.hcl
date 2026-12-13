terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_modules/database/rds"
}

locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  rds_vars = read_terragrunt_config(find_in_parent_folders("rds.hcl"))
  network  = local.rds_vars.locals.network

  name = lower(format("%s-%s", local.name_prefix, basename(get_terragrunt_dir())))
}

dependency "vpc" {
  config_path = "${dirname(find_in_parent_folders("region.hcl"))}/network/${local.network}/vpc"

  mock_outputs = {
    vpc_id          = "vpc-00000000000000000"
    public_subnets  = ["subnet-11111111111111111", "subnet-22222222222222222"]
    private_subnets = ["subnet-33333333333333333", "subnet-44444444444444444"]
  }
}

inputs = {
  name = local.name

  engine         = "aurora-postgresql"
  engine_version = "17"
  database_name  = "postgres"

  subnet_ids = dependency.vpc.outputs.private_subnets
}
