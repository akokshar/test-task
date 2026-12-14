locals {
  database_secret_key = format("%s-rds", var.name)
}

resource "random_string" "master_password" {
  length           = var.generated_master_password_length
  special          = true
  override_special = "-" # URL-safe: only letters, digits and '-'
}

resource "aws_db_subnet_group" "this" {
  name        = var.name
  subnet_ids  = var.subnet_ids
  description = var.name
}

data "aws_subnet" "this" {
  for_each = toset(var.subnet_ids)

  id = each.key
}

resource "aws_security_group" "this" {
  name        = var.name
  description = format("Allow connections to %s database", var.name)
  vpc_id      = aws_db_subnet_group.this.vpc_id
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = toset(var.subnet_ids)

  security_group_id = aws_security_group.this.id
  cidr_ipv4         = data.aws_subnet.this[each.key].cidr_block
  ip_protocol       = "tcp"
  from_port         = var.listen_port
  to_port           = var.listen_port
}

resource "aws_vpc_security_group_egress_rule" "any" {
  security_group_id = aws_security_group.this.id

  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}

resource "aws_rds_cluster" "this" {
  cluster_identifier = var.name
  engine             = var.engine

  engine_mode    = "provisioned"
  engine_version = var.engine_version
  database_name  = var.database_name

  master_username = var.master_username
  master_password = random_string.master_password.result

  storage_encrypted = true

  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : coalesce(var.final_snapshot_identifier, format("%s-final", var.name))
  apply_immediately         = var.apply_immediately

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]

  backup_retention_period = var.backup_retention_period

  serverlessv2_scaling_configuration {
    min_capacity = var.min_capacity
    max_capacity = var.max_capacity
  }
}

resource "aws_rds_cluster_instance" "this" {
  count = var.instance_count

  identifier         = format("%s-%d", var.name, count.index)
  cluster_identifier = aws_rds_cluster.this.id
  instance_class     = "db.serverless"
  engine             = aws_rds_cluster.this.engine
  engine_version     = aws_rds_cluster.this.engine_version
  apply_immediately  = var.apply_immediately
}

resource "aws_secretsmanager_secret" "this" {
  name = local.database_secret_key
}

resource "aws_secretsmanager_secret_version" "this" {
  secret_id = aws_secretsmanager_secret.this.id
  secret_string = jsonencode({
    username = var.master_username
    password = random_string.master_password.result
    endpoint = aws_rds_cluster.this.endpoint
    database = var.database_name
  })
}
