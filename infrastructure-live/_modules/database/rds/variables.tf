variable "name" {
  type = string
}

variable "listen_port" {
  type    = number
  default = 5432
}

variable "master_username" {
  type    = string
  default = "postgres"
}

variable "generated_master_password_length" {
  type    = number
  default = 8
}

variable "database_name" {
  type    = string
  default = "postgres"
}

variable "subnet_ids" {
  description = "List of aws_subnet object ids to created database's subnet_group"
  type        = list(string)
  default     = []
}

variable "engine" {
  type    = string
  default = "aurora-postgresql"
}

variable "engine_version" {
  type    = string
  default = "17"
}

variable "skip_final_snapshot" {
  description = "Delete the cluster without taking a final snapshot. Keep false for any database whose data matters."
  type        = bool
  default     = false
}

variable "final_snapshot_identifier" {
  description = "Name of the snapshot taken when the cluster is deleted (ignored if skip_final_snapshot = true). Defaults to \"<name>-final\"."
  type        = string
  default     = null
}

variable "apply_immediately" {
  description = "Apply modifications right away instead of in the next maintenance window. May briefly interrupt connections."
  type        = bool
  default     = false
}

variable "min_capacity" {
  description = "Minimum Aurora Serverless v2 capacity in ACUs (0.5 ACU steps; 0 enables auto-pause on supported versions)."
  type        = number
  default     = 0.5
}

variable "max_capacity" {
  description = "Maximum Aurora Serverless v2 capacity in ACUs."
  type        = number
  default     = 2
}

variable "instance_count" {
  description = "Number of db.serverless instances. 1 = writer only; 2+ adds readers in other AZs for failover."
  type        = number
  default     = 1
}

variable "backup_retention_period" {
  type = number
  default = 7
}
