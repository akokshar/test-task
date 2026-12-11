include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "helm-chart" {
  path           = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/eks/helm-chart.hcl"
  merge_strategy = "deep" // to access eks dependency
}

dependency "sa_role" {
  config_path = "${dirname(find_in_parent_folders("eks.hcl"))}/sa-roles/external-secrets"
}

# dependency "eks" {
#   config_path = "${dirname(find_in_parent_folders("eks.hcl"))}/cluster"
# }

inputs = {
  release_name  = basename(get_terragrunt_dir())
  repository    = "https://charts.external-secrets.io"
  chart         = "external-secrets"
  chart_version = "0.17.0"

  values = [
    templatefile("./values.yaml", {
      roleArn = dependency.sa_role.outputs.arn
    })
  ]
}
