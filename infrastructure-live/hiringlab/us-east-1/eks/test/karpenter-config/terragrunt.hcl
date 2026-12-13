include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "k8s_manifests" {
  path = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/eks/k8s-manifest.hcl"
}

dependency "eks" {
  config_path = "${dirname(find_in_parent_folders("eks.hcl"))}/cluster"
}

dependencies {
  paths = [
    "${dirname(find_in_parent_folders("eks.hcl"))}/karpenter"
  ]
}

inputs = {
  yaml_manifests = merge(
    {
      node_class = templatefile("./node-class.yaml", {
        name               = "default"
        cluster_name       = dependency.eks.outputs.cluster_name
        cluster_version    = dependency.eks.outputs.cluster_version
        security_group_ids = [dependency.eks.outputs.node_security_group_id]
        role               = dependency.eks.outputs.eks_managed_node_groups["system"].iam_role_name
      })
      node_pool = templatefile("./node-pool.yaml", {
        name           = "default"
        nodeclass_name = "default"
      })
    }
  )
}
