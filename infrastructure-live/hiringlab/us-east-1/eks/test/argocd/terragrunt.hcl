include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "helm-chart" {
  path           = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/eks/helm-chart.hcl"
  merge_strategy = "deep" // to access eks dependency
}

locals {
  release_name = basename(get_terragrunt_dir())
  domain = "argocd.hiringlab.test"

  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  eks_vars     = read_terragrunt_config(find_in_parent_folders("eks.hcl"))
  cluster_name = format("%s-%s", local.name_prefix, local.eks_vars.locals.name)
}

inputs = {
  release_name  = local.release_name
  repository    = "https://argoproj.github.io/argo-helm"
  chart         = "argo-cd"
  chart_version = "10.20.9"

  values = [
    templatefile("./values.yaml", {
      domain               = local.domain
      load_balancer_name   = local.cluster_name
    })
  ]
}
