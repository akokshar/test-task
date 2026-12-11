resource "kubernetes_manifest" "this" {
  for_each = var.yaml_manifests

  field_manager {
    force_conflicts = true
  }

  manifest = yamldecode(each.value)
}
