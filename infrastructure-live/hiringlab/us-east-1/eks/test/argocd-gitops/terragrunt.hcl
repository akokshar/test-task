include "root" {
  path = find_in_parent_folders("root.hcl")
}

include "k8s_manifests" {
  path = "${dirname(find_in_parent_folders("root.hcl"))}/_envcommon/eks/k8s-manifest.hcl"
}

dependency "argocd" {
  config_path = "${dirname(find_in_parent_folders("eks.hcl"))}/argocd"
}

dependency "gitops_ssh_key" {
  config_path = "${dirname(find_in_parent_folders("region.hcl"))}/secrets/gitops-ssh-key"
}

inputs = {
  yaml_manifests = merge(
    {
      secret_store = templatefile("./secret-store.yaml", {
        namespace = dependency.argocd.outputs.namespace
      })
      test-task-gitops-repo = templatefile("./test-task-gitops-repo.yaml", {
        namespace           = dependency.argocd.outputs.namespace
        ssh_key_secret_name = dependency.gitops_ssh_key.outputs.key_pair_name
      })
      bootstrap-app = templatefile("./bootstrap-app.yaml", {
        namespace = dependency.argocd.outputs.namespace
      })
    }
  )
}
