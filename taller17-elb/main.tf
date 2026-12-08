#Taller 17 - Load Balancer

# Configuración del proveedor de AWS
provider "aws" {
  region = "us-east-1"
}

#Creamos el security group para las instancias EC2
resource "aws_security_group" "mi-sg-elb-instancias-db" {
  name        = "mi-security-group-terraform-elb-instancias"
  description = "SG para las instancias que se conectan al ELB"
  vpc_id      = "vpc-0e98e541547cc6d96"
}

#Creamos el security group para el ELB
resource "aws_security_group" "mi-sg-elb-db" {
  name        = "mi-security-group-terraform-elb"
  description = "SG para el ELB"
  vpc_id      = "vpc-0e98e541547cc6d96"
}

#Reglas SG instancias
#Entrada
#Entrada HTTP desde el ELB
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-instancias-http" {
  security_group_id = aws_security_group.mi-sg-elb-instancias-db.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  referenced_security_group_id = aws_security_group.mi-sg-elb-db.id
}
#Entrada SSH
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-instancias-ssh" {
  security_group_id = aws_security_group.mi-sg-elb-instancias-db.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

#Salida
#Salida a internet all trafic
resource "aws_vpc_security_group_egress_rule" "regla-salida-instancias-internet" {
  security_group_id = aws_security_group.mi-sg-elb-instancias-db.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

#Reglas SG ELB
#Entrada
#Entrada HTTP 
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-elb-http" {
  security_group_id = aws_security_group.mi-sg-elb-db.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

#Salida
#Salida HTTP hacia las instancias
resource "aws_vpc_security_group_egress_rule" "regla-salida-elb-http" {
  security_group_id            = aws_security_group.mi-sg-elb-db.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.mi-sg-elb-instancias-db.id
} 

#Creación de 3 instancias EC2
resource "aws_instance" "mi-instancia-elb" {
  count         = 3
  ami           = "ami-0c230065b91270bc6"
  instance_type = "t2.micro"
  key_name      = "mi-primera-llaves-db"
  vpc_security_group_ids = [aws_security_group.mi-sg-elb-instancias-db.id]
  tags = {
    Name = "taller17-instancia-${count.index + 1}"
  }
}