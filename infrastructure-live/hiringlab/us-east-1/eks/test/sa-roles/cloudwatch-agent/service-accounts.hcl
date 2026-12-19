locals {
  service_accounts = {
    cloudwatch-agent = [
      "amazon-cloudwatch-observability-controller-manager",
      # "cloudwatch-agent"
    ]
  }
}
