terraform {
  source = "${dirname(find_in_parent_folders("root.hcl"))}/_modules/kubernetes//helm-chart"
}

locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  eks_vars     = read_terragrunt_config(find_in_parent_folders("eks.hcl"))
  cluster_name = format("%s-%s", local.name_prefix, local.eks_vars.locals.name)
}

dependencies {
  paths = [
    "${get_terragrunt_dir()}/../cluster"
  ]
}
# dependency "eks" {
#   config_path = "${get_terragrunt_dir()}/../cluster"
# }

generate "helm_provider" {
  path      = "helm.tf"
  if_exists = "overwrite"
  contents  = <<EOF
data "aws_eks_cluster" "cluster" {
  name = "${local.cluster_name}"
}

data "aws_eks_cluster_auth" "cluster" {
  name = "${local.cluster_name}"
}

provider "helm" {
  kubernetes = {
    host                   = data.aws_eks_cluster.cluster.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.cluster.token
  }
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.cluster.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.cluster.token
}

EOF
}

inputs = {
  release_name  = basename(get_terragrunt_dir())
}
