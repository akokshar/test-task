include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "helm-chart" {
  path           = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/eks/helm-chart.hcl"
  merge_strategy = "deep" // to access eks dependency
}

dependency "sa_role" {
  config_path = "${dirname(find_in_parent_folders("eks.hcl"))}/sa-roles/karpenter"
}

# dependency "eks" {
#   config_path = "${dirname(find_in_parent_folders("eks.hcl"))}/cluster"
# }

locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  eks_vars     = read_terragrunt_config(find_in_parent_folders("eks.hcl"))
  cluster_name = format("%s-%s", local.name_prefix, local.eks_vars.locals.name)
}

inputs = {
  # release_name  = basename(get_terragrunt_dir())
  repository    = "oci://public.ecr.aws/karpenter"
  chart         = "karpenter"
  chart_version = "1.9.0"
  skip_crds     = false

  values = [
    templatefile("./values.yaml", {
      roleArn     = dependency.sa_role.outputs.arn
      clusterName = local.cluster_name
      # clusterName = dependency.eks.outputs.cluster_name
  })]
}
