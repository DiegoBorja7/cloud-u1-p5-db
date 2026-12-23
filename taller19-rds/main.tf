provider "aws" {
  region = "us-east-1"
}

# ==========================================
# SECURITY GROUP
# ==========================================
resource "aws_security_group" "mi-sg-rds" {
  name        = "mi-security-group-rds"
  description = "Security Group PostgreSQL"
  vpc_id      = "vpc-06019109c159cffac"
  tags = {
    Name = "SG-RDS"
  }
}

# Permitir conexiones PostgreSQL desde la VPC
resource "aws_vpc_security_group_ingress_rule" "postgresql" {
  security_group_id = aws_security_group.mi-sg-rds.id
  cidr_ipv4         = "172.31.0.0/16"
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
}

# ==========================================
# DB SUBNET GROUP
# ==========================================
resource "aws_db_subnet_group" "mi-subnet-group" {
  name = "mi-subnet-group-rds"
  subnet_ids = [
    "subnet-097d4ea5ba1585158", # us-east-1a
    "subnet-009bccdabd89f65fe", # us-east-1b
    "subnet-0bcd6f77eeb733e9f"  # us-east-1c
  ]
  tags = {
    Name = "Mi-Subnet-Group-RDS"
  }
}
# ==========================================
# RDS MULTI-AZ CLUSTER
# ==========================================
resource "aws_rds_cluster" "mi-cluster" {
  cluster_identifier        = "mi-cluster-postgresql"
  engine                    = "postgres"
  engine_version            = "16"
  db_cluster_instance_class = "db.c6gd.medium"
  # Almacenamiento
  allocated_storage = 100
  storage_type      = "io1"
  iops              = 1000
  # Base de datos
  database_name   = "databasetaller19"
  master_username = "postgres"
  master_password = "postgres"
  port            = 5432
  # Zonas de disponibilidad
  availability_zones = [
    "us-east-1a",
    "us-east-1b",
    "us-east-1c"
  ]
  # Configuracion de red
  db_subnet_group_name = aws_db_subnet_group.mi-subnet-group.name
  vpc_security_group_ids = [
    aws_security_group.mi-sg-rds.id
  ]
  publicly_accessible = false
  # Backups y seguridad
  backup_retention_period = 1
  storage_encrypted       = true
  # Facilitar la eliminacion en el taller
  skip_final_snapshot = true
  deletion_protection = false
  tags = {
    Name = "Mi-Cluster-PostgreSQL"
  }
}

resource "aws_db_cluster_snapshot" "mi-backup" {
  db_cluster_identifier          = aws_rds_cluster.mi-cluster.id
  db_cluster_snapshot_identifier = "mi-snapshot-22122026-terraform"
}

# ==========================================
# OUTPUTS
# ==========================================
output "rds_cluster_endpoint" {
  description = "Endpoint de escritura (Writer) del cluster PostgreSQL"
  value       = aws_rds_cluster.mi-cluster.endpoint
}

output "rds_cluster_reader_endpoint" {
  description = "Endpoint de solo lectura (Reader) del cluster PostgreSQL"
  value       = aws_rds_cluster.mi-cluster.reader_endpoint
}

output "rds_cluster_port" {
  description = "Puerto de conexion PostgreSQL"
  value       = aws_rds_cluster.mi-cluster.port
}
