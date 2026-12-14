output "database_secret_key" {
  value = local.database_secret_key
}

output "cluster_arn" {
  description = "Aurora cluster ARN, e.g. for the backup module's resource_arns."
  value       = aws_rds_cluster.this.arn
}
