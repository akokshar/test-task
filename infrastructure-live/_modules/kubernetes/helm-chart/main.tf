locals {
  namespace = var.namespace != null ? var.namespace : var.release_name
}

resource "helm_release" "this" {
  name             = var.release_name
  repository       = var.repository
  chart            = var.chart
  version          = var.chart_version
  namespace        = local.namespace
  create_namespace = true
  wait             = true
  wait_for_jobs    = true
  timeout          = var.helm_timeout
  skip_crds        = var.skip_crds

  atomic            = true
  dependency_update = true

  values = var.values

  set = [
    for s in var.set : {
      name  = s.name
      value = s.value
      type  = s.type
    }
  ]
}

module "kubernetes_manifests" {
  source = "../yaml-manifest"

  yaml_manifests = var.extra_yaml_manifests
}

# TODO: does not work for CRs which definitions are creted by the same chart
#resource "kubernetes_manifest" "this" {
#  for_each = var.extra_yaml_manifests
#
#  manifest = yamldecode(each.value)
#
#  depends_on = [
#    helm_release.this
#  ]
#}
