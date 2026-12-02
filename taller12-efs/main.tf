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

  # Permite conexiones NFS desde el grupo de seguridad de las instancias.
  ingress {
    from_port       = 2049
    to_port         = 2049
    protocol        = "tcp"
    security_groups = [aws_security_group.mi-sg-efs-instancias-db-14.id]
  }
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
  security_group_id            = aws_security_group.mi-sg-efs-instancias-db-14.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.mi-sg-efs-db-14.id #defino el grupo de seguridad de destino
}

#Salia a internet all trafic
resource "aws_vpc_security_group_egress_rule" "regla-salida-instancias-internet" {
  security_group_id = aws_security_group.mi-sg-efs-instancias-db-14.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# Sistema de archivos compartido entre las instancias, cifrado en reposo.
resource "aws_efs_file_system" "efs" {
  creation_token = "taller12-efs"
  encrypted      = true

  tags = {
    Name = "taller12-efs"
  }
}

# Conecta el EFS a la subnet donde está la primera instancia.
resource "aws_efs_mount_target" "efs" {
  file_system_id  = aws_efs_file_system.efs.id
  subnet_id       = var.subnet_id
  security_groups = [aws_security_group.mi-sg-efs-db-14.id]
}

# declaracion de los recursos de AWS
resource "aws_instance" "mi_instancia_efs" {
  ami           = var.ami_id         # Amazon Linux
  instance_type = var.tipo_instancia # tipo
  key_name      = var.nombre_llave   # el par de llaves
  subnet_id     = var.subnet_id
  #security_groups = [ aws_security_group.mi-sg-efs-instancias.name ]
  count = var.cantidad_instancia
  tags = {
    Name = "Mi instancia EFS - ${count.index + 1}" # Nombre de la instancia
  }
  vpc_security_group_ids = [aws_security_group.mi-sg-efs-instancias-db-14.id] #asignamos el security group a la instancia

  # Instala el cliente EFS y monta el sistema al iniciar cada instancia.
  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail

    EFS_ID="${aws_efs_file_system.efs.id}"

    if command -v dnf >/dev/null 2>&1; then
      dnf install -y amazon-efs-utils
    elif command -v yum >/dev/null 2>&1; then
      yum install -y amazon-efs-utils
    else
      echo "No se encontró dnf ni yum para instalar amazon-efs-utils" >&2
      exit 1
    fi

    mkdir -p /mnt/efs
    for attempt in $(seq 1 12); do
      if mountpoint -q /mnt/efs; then
        break
      fi
      if mount -t efs -o tls "$EFS_ID":/ /mnt/efs; then
        break
      fi
      sleep 10
    done
    mountpoint -q /mnt/efs
    printf '%s\n' "$EFS_ID:/ /mnt/efs efs _netdev,tls 0 0" >> /etc/fstab
  EOF

  # Fuerza el reemplazo para ejecutar user_data desde el primer arranque.
  user_data_replace_on_change = true
  depends_on                  = [aws_efs_mount_target.efs]
}
