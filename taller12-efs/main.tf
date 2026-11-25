# Configuracion del proveedor AWS
provider "aws" {
  region = var.region #region donde se deplegaran los recursos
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

#Reglas SG instancias
#Entrada
#Entrada SSH
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-instancias-ssh" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-db-14.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}
#Salida
#Salida EFS
resource "aws_vpc_security_group_egress_rule" "regla-salida-instancias-efs" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-db-14.id
  ip_protocol       = "tcp"
  from_port         = 2049
  to_port           = 2049
  referenced_security_group_id = aws_security_group.mi-sg-efs-db-14.id #defino el grupo de seguridad de destino
}

#Salia a internet all trafic
resource "aws_vpc_security_group_egress_rule" "regla-salida-instancias-internet" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-db-14.id
  ip_protocol       = "-1"
  from_port         = 0
  to_port           = 0
  cidr_ipv4         = "0.0.0.0/0"
}

#Reglas SG EFS
#Entrada
#Entrada EFS
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-efs" {
  security_group_id = aws_security_group.mi-sg-efs-db-14.id
  ip_protocol       = "tcp"
  from_port         = 2049
  to_port           = 2049
  referenced_security_group_id = aws_security_group.mi-sg-efs-instancias-db-14.id #defino el grupo de seguridad de origen
}
#Salida
#No Requiere reglas de salida, ya que el EFS no necesita salir a internet ni a otras instancias

# declaracion de los recursos de AWS
resource "aws_instance" "mi_instancia_efs" {
  ami           = var.ami_id         # Amazon Linux
  instance_type = var.tipo_instancia # tipo
  key_name      = var.nombre_llave   # el par de llaves
  #security_groups = [ aws_security_group.mi-sg-efs-instancias.name ]
  count = var.cantidad_instancia
  tags = {
    Name = "Mi instancia EFS - ${count.index + 1}" # Nombre de la instancia
  }
  vpc_security_group_ids = [aws_security_group.mi-sg-efs-instancias.id] #asignamos el security group a la instancia
}
