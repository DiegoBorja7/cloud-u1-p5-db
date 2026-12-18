#Repaso para la Evaluacion Sumativa 1
#Plataforma Web Corporativa de Alta Disponibilidad con ALB y Almacenamiento Compartido EFS en Terraform

# Configuración del proveedor de AWS
provider "aws" {
  region = var.region
}

# =======================================================
# 1. GRUPOS DE SEGURIDAD 
# =======================================================

#Creamos el security group para las instancias EC2
resource "aws_security_group" "mi-sg-instancias-db" {
  name        = "mi-security-group-terraform-instancias"
  description = "SG para las instancias que se conectan al ELB"
  vpc_id      = var.vpc_id
  tags = {
    Name = "sg-instancias-db"
  }
}

#Creamos el security group para el ELB
resource "aws_security_group" "mi-sg-elb-db" {
  name        = "mi-security-group-terraform-elb"
  description = "SG para el ELB"
  vpc_id      = var.vpc_id
  tags = {
    Name = "sg-elb-db"
  }
}

#Creamos el security group para el EFS
resource "aws_security_group" "mi-sg-efs-db" {
  name        = "mi-security-group-terraform-efs"
  description = "para instancias de terraform para efs"
  vpc_id      = var.vpc_id
  tags = {
    Name = "sg-efs-db"
  }
}

# --- Reglas SG instancias
#Entrada
#Entrada HTTP desde el ELB
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-instancias-http" {
  security_group_id            = aws_security_group.mi-sg-instancias-db.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.mi-sg-elb-db.id
}
#Entrada SSH
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-instancias-ssh" {
  security_group_id = aws_security_group.mi-sg-instancias-db.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}
#Salida
#Salida NFS al EFS
resource "aws_vpc_security_group_egress_rule" "regla-salida-instancias-nfs" {
  security_group_id            = aws_security_group.mi-sg-instancias-db.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.mi-sg-efs-db.id
}
#Salida a internet all trafic
resource "aws_vpc_security_group_egress_rule" "regla-salida-instancias-internet" {
  security_group_id = aws_security_group.mi-sg-instancias-db.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# --- Reglas SG ELB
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
  referenced_security_group_id = aws_security_group.mi-sg-instancias-db.id
}

# --- Reglas SG EFS
#Entrada
#Entrada NFS desde las instancias
resource "aws_vpc_security_group_ingress_rule" "regla-entrada-efs-instancias" {
  security_group_id            = aws_security_group.mi-sg-efs-db.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.mi-sg-instancias-db.id
}

# =========================================================================
# 2. SISTEMA DE ARCHIVOS COMPARTIDO AMAZON EFS
# =========================================================================

#Crear el sistema de archivos compartido EFS
resource "aws_efs_file_system" "efs" {
  creation_token = "mi-efs"
  encrypted      = true
  tags = {
    Name = "repaso-efs"
  }
}

resource "aws_efs_mount_target" "efs_mt" {
  count           = var.cantidad_instancia
  file_system_id  = aws_efs_file_system.efs.id
  subnet_id       = var.subnet_id[count.index] #subnet donde se creará el mount target
  security_groups = [aws_security_group.mi-sg-efs-db.id]
}

# =========================================================================
# 3. APPLICATION LOAD BALANCER (ALB + TARGET GROUP + LISTENER)
# =========================================================================

#Crear el ALB
resource "aws_lb" "mi-alb" {
  name               = "mi-alb-terraform"
  internal           = false //false = balanceador publico, true = balanceador privado
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb-db.id]
  subnets            = var.subnet_id //subnets publicas de la VPC
  tags = {
    Name = "repaso-mi-alb-terraform"
  }
}

#Crear el target group
resource "aws_lb_target_group" "mi-target-group" {
  name                          = "mi-target-group-terraform"
  port                          = 80
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "instance"
  vpc_id                        = var.vpc_id    //VPC donde se encuentra las instancias EC2
  load_balancing_algorithm_type = "round_robin" //algoritmo de balanceo de carga

  health_check {
    enabled             = true   //habilitar el health check
    protocol            = "HTTP" //protocolo del health check
    port                = 80
    path                = "/" //ruta del health check
    interval            = 30  //intervalo de tiempo entre cada health check
    timeout             = 5   //tiempo de espera para el health check
    healthy_threshold   = 2   //numero de veces que debe pasar el health check para considerarse saludable
    unhealthy_threshold = 2   //numero de veces que debe fallar el health check para consider
    matcher             = "200"
  }

  tags = {
    Name = "repaso-mi-target-group-terraform"
  }
}

#Asociar las instancias EC2 al target group
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  count            = var.cantidad_instancia
  target_group_arn = aws_lb_target_group.mi-target-group.arn          //ARN del target group (Nombre de Recurso de Amazon) 
  target_id        = aws_instance.mi-instancia-repaso[count.index].id //ID de la instancia EC2
  port             = 80                                               //Puerto de la instancia EC2
}

#Crear el listener del ALB
resource "aws_lb_listener" "mi-listener" {
  load_balancer_arn = aws_lb.mi-alb.arn //ARN del ALB
  port              = 80                //Puerto del ALB
  protocol          = "HTTP"            //Protocolo del ALB
  default_action {
    type             = "forward"                               //Tipo de acción del listener
    target_group_arn = aws_lb_target_group.mi-target-group.arn //ARN del target group
  }
}

#Creación de instancias EC2
resource "aws_instance" "mi-instancia-repaso" {
  count                  = var.cantidad_instancia
  ami                    = var.ami_id
  instance_type          = var.tipo_instancia
  key_name               = var.nombre_llave
  vpc_security_group_ids = [aws_security_group.mi-sg-instancias-db.id]
  subnet_id              = var.subnet_id[count.index]
  tags = {
    Name = "repaso-instancia-${count.index + 1}"
  }
  # Lee y envía el script userdata-respaso.sh como user data al crear cada instancia.
  user_data = templatefile("${path.module}/userdata-repaso.sh", {
    efs_id = aws_efs_file_system.efs.id
  })
  user_data_replace_on_change = true
  depends_on                  = [aws_efs_mount_target.efs_mt]
}
