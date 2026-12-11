terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_modules/iam//role"
}

locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  eks_vars     = read_terragrunt_config(find_in_parent_folders("eks.hcl"))
  cluster_name = format("%s-%s", local.name_prefix, local.eks_vars.locals.name)

  sa_vars = read_terragrunt_config("service-accounts.hcl")
  subs = flatten([for ns, sas in local.sa_vars.locals.service_accounts :
    [for sa in sas : format("system:serviceaccount:%s:%s", ns, sa)]
  ])
}

dependency "eks" {
  config_path = "${dirname(find_in_parent_folders("eks.hcl"))}/cluster"
}

inputs = {
  name = format("%s_%s", local.cluster_name, basename(get_terragrunt_dir()))
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = dependency.eks.outputs.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${dependency.eks.outputs.oidc_provider}:sub" = local.subs
            "${dependency.eks.outputs.oidc_provider}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}
