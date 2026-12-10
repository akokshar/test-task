locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  region_vars   = read_terragrunt_config(find_in_parent_folders("region.hcl"))
  aws_region    = local.region_vars.locals.aws_region

  account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl"))
  account_name = local.account_vars.locals.account_name
  account_id   = local.account_vars.locals.account_id

  environment_vars = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  environment_name = local.environment_vars.locals.environment_name

  tags = merge(
    {
      Terraform = path_relative_to_include()
    },
    lookup(local.environment_vars.locals, "tags", {})
  )

  remote_state_bucket_name = lower(format("%s-%s-%s-terraform-state", local.name_prefix, local.account_name, local.aws_region))
  # remote_state_region           = "us-east-1"
  # remote_state_account_name     = "management"
  # terrafrom_backend_assume_role = lookup(local.common_vars.locals.accounts[local.remote_state_account_name], "role_arn", null) == null ? {} : {
  #   assume_role = {
  #     role_arn = local.common_vars.locals.accounts[local.remote_state_account_name].role_arn
  #   }
  # }
  terraform_role_arn = local.account_vars.locals.terraform_role_arn
}

remote_state {
  disable_dependency_optimization = false
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = merge(
    {
      bucket         = local.remote_state_bucket_name
      key            = format("%s/terraform.tfstate", path_relative_to_include())
      # dynamodb_table = "terraform-state-locks"
      region         = local.aws_region
      encrypt        = true
    },
    # local.terrafrom_backend_assume_role
  )
}

generate "aws_provider" {
  path      = "aws.tf"
  if_exists = "overwrite"
  contents  = <<EOF
provider "aws" {
  region  = "${local.aws_region}"
  allowed_account_ids = ["${local.account_id}"]
  %{if local.terraform_role_arn != null}
  assume_role  {
    role_arn = "${local.terraform_role_arn}"
  }
  %{endif}
  default_tags {
    tags = ${jsonencode(local.tags)}
  }
}
EOF
}

generate "versions" {
  path = "version.tf"
  if_exists = "overwrite"
  contents = <<EOF
terraform {
  required_version = ">= 1.9.8"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.75.0, < 6.75.1"
    }
  }
}
EOF
}

inputs = {
  aws_region  = local.aws_region
  account_id  = local.account_id
  name_prefix = local.name_prefix
  environment_name = local.environment_name
}
