#Taller 17 - Load Balancer

# Configuración del proveedor de AWS
provider "aws" {
  region = "us-east-1"
}

#Creamos el security group para las instancias
resource "aws_security_group" "mi-sg-efs-instancias-db-14" {
  name        = "mi-security-group-terraform-efs-instancias"
  description = "SG para las instancias"
  vpc_id      = "vpc-0e98e541547cc6d96"
}

#Creamos el security group para el EFS
resource "aws_security_group" "mi-sg-efs-db-14" {
  name        = "mi-security-group-terraform-efs"
  description = "para instancias de terraform para efs"
  vpc_id      = "vpc-0e98e541547cc6d96"
}