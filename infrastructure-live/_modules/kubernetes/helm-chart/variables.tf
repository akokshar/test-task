variable "release_name" {
  type        = string
  description = "Release name. The length must not be longer than 53 characters"
}

variable "repository" {
  type        = string
  default     = null
  description = "Repository where to locate the requested chart. If is a URL the chart is installed without installing the repository"
}

variable "chart" {
  type        = string
  description = "Chart name to be installed."
}

variable "chart_version" {
  type        = string
  default     = null
  description = "Specify the exact chart version to install. If this is not specified, the latest version is installed."
}

variable "upgrade_install" {
  description = "If true, the provider will install the release at the specified version even if a release not controlled by the provider is present: this is equivalent to running 'helm upgrade --install' with the Helm CLI"
  type        = bool
  default     = false
}

variable "namespace" {
  type        = string
  default     = null
  description = "The namespace to deploy the chart into. Defaults to the chart `release_name`"
}

variable "values" {
  type        = list(string)
  default     = []
  description = "List of values in raw yaml format to pass to helm"
}

variable "helm_timeout" {
  description = "Time in seconds to wait for any individual kubernetes operation"
  type        = number
  default     = 300
}

variable "set" {
  type = set(object({
    name  = string
    value = string
    type  = optional(string)
  }))
  default     = []
  description = "Custom values to be merged with the values."
}

variable "skip_crds" {
  description = "If set, no CRDs will be installed. By default, CRDs are installed if not already present."
  type = bool
  default = false
}

variable "extra_yaml_manifests" {
  type    = map(string)
  default = {}
}
