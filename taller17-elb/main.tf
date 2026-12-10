#Taller 18 - Load Balancer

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

#Crear el ALB
resource "aws_lb" "mi-alb" {
  name               = "mi-alb-terraform"
  internal           = false //false = balanceador publico, true = balanceador privado
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb-db.id]
  subnets            = ["subnet-0898b1ee34ac81200", "subnet-0b2b65eca4fa11174", "subnet-0e1e83484610a2481", "subnet-08e31cc812c6f1e01", "subnet-0ccdf2f46069909a1", "subnet-00cc9a233db840a8b"] //subnets publicas de la VPC
    tags = {
    Name = "mi-alb-terraform"
  }
}


#Crear el target group
resource "aws_lb_target_group" "mi-target-group" {
  name     = "mi-target-group-terraform"
  port     = 80
  protocol = "HTTP"
  protocol_version = "HTTP1"
  target_type = "instance"
  vpc_id   = "vpc-0e98e541547cc6d96" //VPC donde se encuentra las instancias EC2
  load_balancing_algorithm_type = "round_robin" //algoritmo de balanceo de carga
  health_check {
    enabled = true //habilitar el health check
    protocol = "HTTP" //protocolo del health check
    port = 80 
    path = "/" //ruta del health check
    interval = 30 //intervalo de tiempo entre cada health check
    timeout = 5 //tiempo de espera para el health check
    healthy_threshold = 2 //numero de veces que debe pasar el health check para considerarse saludable
    unhealthy_threshold = 2   //numero de veces que debe fallar el health check para consider
    matcher = "200"
  }
  tags = {
    Name = "mi-target-group-terraform"
  }
}

#Asociar las instancias EC2 al target group
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  count            = 3
  target_group_arn = aws_lb_target_group.mi-target-group.arn //ARN del target group (Nombre de Recurso de Amazon) 
  target_id        = aws_instance.mi-instancia-elb[count.index].id //ID de la instancia EC2
  port             = 80 //Puerto de la instancia EC2
}

#Crear el listener del ALB
resource "aws_lb_listener" "mi-listener" {
  load_balancer_arn = aws_lb.mi-alb.arn //ARN del ALB
  port              = 80 //Puerto del ALB
  protocol          = "HTTP" //Protocolo del ALB
  default_action {
    type             = "forward" //Tipo de acción del listener
    target_group_arn = aws_lb_target_group.mi-target-group.arn //ARN del target group
  }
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
  # Lee y envía el script userdata.sh como user data al crear cada instancia.
  user_data = file("${path.module}/userdata.sh")
}