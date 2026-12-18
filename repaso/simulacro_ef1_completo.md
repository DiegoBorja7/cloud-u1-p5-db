# Simulacro Proyectado — Evaluación Sumativa Final I (Prueba + Paso a Paso + Solución Maestra)

Este documento integra **exclusivamente** la materia vista en clases dentro de `Resources/` ([taller8-ec2](file:///C:/Users/Diego/OneDrive/Resources/Computación%20Grid%20&%20Cloud/Resources/taller8-ec2/main.tf), [taller12-efs](file:///C:/Users/Diego/OneDrive/Resources/Computación%20Grid%20&%20Cloud/Resources/taller12-efs/main.tf) y [taller17-elb](file:///C:/Users/Diego/OneDrive/Resources/Computación%20Grid%20&%20Cloud/Resources/taller17-elb/main.tf)) con el **formato, exigencia y rúbrica reales** de las pruebas pasadas en `Others/`.

---

## Parte 1: Hoja de Examen Proyectada

| Campo | Detalle |
| :--- | :--- |
| **Asignatura** | Computación Grid y Cloud |
| **Evaluación** | Evaluación Sumativa Final I (Práctica) |
| **Tiempo estimado** | 80 minutos |
| **Puntaje total** | 50 puntos |

### Pregunta Única (50 puntos) – Plataforma Web Corporativa de Alta Disponibilidad con ALB y Almacenamiento Compartido EFS en Terraform

#### Escenario
Una organización requiere automatizar mediante **Infraestructura como Código (Terraform)** el despliegue en AWS (`us-east-1`) de su plataforma web corporativa. La solución debe exponer un único punto de acceso público mediante un **Application Load Balancer (ALB)** que distribuya las solicitudes entre **3 instancias EC2 Linux**. Adicionalmente, todas las instancias deben montar automáticamente un sistema de archivos compartido **Amazon EFS** cifrado para mantener una bitácora centralizada de todos los servidores activos del clúster, sin ninguna intervención manual por SSH.

#### Nomenclatura obligatoria
Todos los recursos deben incluir al final las iniciales de tu nombre y apellido (**`db`** por **D**iego **B**orja):
- Security Group del ALB: `ef1-cloud-sg-alb-db`
- Security Group de Instancias EC2: `ef1-cloud-sg-ec2-db`
- Security Group del EFS: `ef1-cloud-sg-efs-db`
- Sistema de archivos Amazon EFS: `ef1-cloud-efs-db`
- Application Load Balancer: `ef1-cloud-alb-db`
- Target Group: `ef1-cloud-tg-db`
- Instancias EC2 (`count = 3`): `ef1-cloud-ec2-db-1`, `ef1-cloud-ec2-db-2`, `ef1-cloud-ec2-db-3`

#### Requerimientos técnicos
1. **Modularización en Terraform:** Organizar el proyecto obligatoriamente en tres archivos: `variables.tf`, `main.tf` y `outputs.tf`. No se deben quemar IDs de red, AMI, llave o cantidad de instancias directamente en `main.tf`.
2. **Aislamiento de Red en 3 Capas (Security Groups modulares):**
   - El tráfico HTTP (`TCP 80`) desde Internet (`0.0.0.0/0`) debe ingresar **únicamente** al Security Group del ALB, y el ALB solo podrá enviar tráfico de salida `TCP 80` hacia el Security Group de las instancias EC2.
   - Las instancias EC2 deben permitir tráfico de entrada `TCP 80` **únicamente** desde el Security Group del ALB (y `TCP 22` para administración/extracción de logs), además de salida `TCP 2049` hacia el SG del EFS y salida a Internet para instalación de paquetes.
   - El sistema Amazon EFS debe permitir tráfico de entrada NFS (`TCP 2049`) **únicamente** desde el Security Group de las instancias EC2.
3. **Almacenamiento Compartido Seguro (Amazon EFS):**
   - Habilitar cifrado en reposo (`encrypted = true`) y desplegar su `aws_efs_mount_target` en la subred de las instancias.
   - Garantizar en Terraform que las instancias EC2 esperen a que el Mount Target exista antes de iniciar su creación (`depends_on`).
4. **Automatización mediante `User Data` (cero configuración manual):**
   - Imprimir mensajes informativos con `echo` en cada etapa para que queden registrados en `cloud-init-output.log`.
   - Instalar `amazon-efs-utils` y Apache (`httpd`).
   - Montar automáticamente el EFS en `/mnt/efs` con cifrado en tránsito TLS (`-o tls`) y registrar la entrada en `/etc/fstab` (`_netdev,tls`) para persistencia ante reinicios.
   - Registrar el arranque de cada instancia agregando una línea con su `Hostname`, `IP`, `EFS_ID` y `Fecha` en el archivo compartido `/mnt/efs/registro_nodos.txt`, y enlazarlo a `/var/www/html/registro_nodos.txt`.
   - Generar en `/var/www/html/index.html` una página web personalizada que muestre tu **nombre completo** y, dinámicamente, el **Hostname**, **Dirección IP privada**, **ID del EFS montado**, **Usuario** y **Fecha de despliegue**.
5. **Balanceo de Carga (ALB):**
   - Configurar `aws_lb` público (`application`), `aws_lb_target_group` con algoritmo `round_robin` y `health_check` HTTP en `/` (`matcher = "200"`, intervalo `30`, timeout `5`, umbrales `2`), `aws_lb_listener` en puerto `80` (`forward`) y el registro automático de las 3 instancias.
6. **Salidas (`outputs.tf`):**
   - Exponer: URL pública del ALB, ID del EFS, DNS del EFS, lista de IDs de instancias (`[*]`), lista de IPs públicas de instancias (`[*]`) y total de instancias creadas (`length()`).

#### Arquitectura Objetivo

```mermaid
flowchart LR
    User["Navegador Usuario (0.0.0.0/0)"] -- "HTTP :80" --> SG_ALB["ef1-cloud-sg-alb-db"]
    SG_ALB --> ALB["ALB: ef1-cloud-alb-db"]
    ALB --> TG["Target Group: ef1-cloud-tg-db (round_robin)"]
    TG -- "HTTP :80 (solo SG_ALB)" --> SG_EC2["ef1-cloud-sg-ec2-db"]
    SG_EC2 --> N1["ef1-cloud-ec2-db-1 (Apache + /mnt/efs)"]
    SG_EC2 --> N2["ef1-cloud-ec2-db-2 (Apache + /mnt/efs)"]
    SG_EC2 --> N3["ef1-cloud-ec2-db-3 (Apache + /mnt/efs)"]
    SG_EC2 -- "NFS :2049 + TLS (solo SG_EC2)" --> SG_EFS["ef1-cloud-sg-efs-db"]
    SG_EFS --> MT["EFS Mount Target"]
    MT --> EFS["EFS: ef1-cloud-efs-db (registro_nodos.txt)"]
```

#### Rúbrica de Calificación (50 puntos)

| Criterio | Detalle Evaluado | Puntaje |
| :--- | :--- | :---: |
| **1.1 Modularización y Ciclo Terraform** | Estructura limpia en `variables.tf`, `main.tf` y `outputs.tf` (uso de `count`, `[*]`, `length()`) y ejecución sin errores de `validate`, `plan` y `apply`. | **10 pts** |
| **1.2 Seguridad Encadenada (3 SGs)** | Reglas modulares de entrada/salida con `referenced_security_group_id` aislando ALB (`80`), EC2 (`80` solo desde ALB) y EFS (`2049` solo desde EC2). | **10 pts** |
| **1.3 Amazon EFS y Persistencia** | EFS cifrado en reposo, Mount Target, `depends_on`, montaje automático con `-o tls` en `/mnt/efs` y registro persistente en `/etc/fstab`. | **10 pts** |
| **1.4 User Data y Logs `cloud-init`** | Instalación automática de Apache, `echo` informativos por paso, HTML dinámico con datos reales del nodo y los 3 archivos `cloud-init` completos y sin errores. | **10 pts** |
| **1.5 Balanceo ALB + Prueba Compartida** | Página accesible desde la única URL del ALB en las 3 instancias distintas y evidencia de las 3 instancias registradas en `/registro_nodos.txt` del EFS. | **10 pts** |

#### Entregables requeridos para la calificación
1. Archivos `variables.tf`, `main.tf` y `outputs.tf` dentro de tu carpeta de trabajo.
2. Salida o captura de `terraform validate`, `terraform plan`, `terraform apply` y `terraform output`.
3. Los **3 archivos de logs de `User Data`** extraídos de una de las instancias EC2:
   - `cloud-init-output.log` (`/var/log/cloud-init-output.log`)
   - `cloud-init.log` (`/var/log/cloud-init.log`)
   - `user-data.txt` (`/var/lib/cloud/instance/user-data.txt`)
4. **3 capturas** de la página web vistas desde la **única URL del ALB** (mostrando las 3 IPs/Hostnames diferentes) + **1 captura** de `http://<DNS-ALB>/registro_nodos.txt` mostrando los 3 nodos escritos en el EFS compartido + capturas de reglas de los 3 Security Groups.

---

## Parte 2: Guía Paso a Paso para Hacerlo Tú Mismo

Sigue estos 7 pasos para resolverlo en tu máquina y dejar todo listo en una carpeta nueva para que yo te revise y te califique sobre 50:

### Paso 1: Crear la carpeta del simulacro
Abre PowerShell en tu espacio de trabajo y crea una carpeta limpia para no tocar tus talleres originales:
```powershell
mkdir "C:\Users\Diego\OneDrive\Resources\Computación Grid & Cloud\Simulacro-EF1\evidencias"
cd "C:\Users\Diego\OneDrive\Resources\Computación Grid & Cloud\Simulacro-EF1"
```

### Paso 2: Activar tus credenciales de AWS Academy Learner Lab
1. Inicia tu laboratorio en **AWS Academy Learner Lab** -> clic en **AWS Details** -> **Show** junto a *AWS CLI* y copia el bloque `[default]` (`aws_access_key_id`, `aws_secret_access_key`, `aws_session_token`).
2. Pégalo en `C:\Users\Diego\.aws\credentials` y guarda el archivo.
3. *(Verificación rápida)* Tus IDs en `Resources/` corresponden a la VPC `vpc-0e98e541547cc6d96`, la subred `subnet-0898b1ee34ac81200` y el par de llaves `mi-primera-llaves-db`. Si sigues en el mismo Learner Lab, **son exactamente los mismos**.

> [!TIP]
> **Truco para el día del examen real:** Si el profesor les hace usar otro entorno o necesitas confirmar las subredes de tu VPC rápido desde consola AWS, ve a **VPC -> Subnets**, filtra por tu VPC y copia los `subnet-...` (recuerda que el ALB necesita al menos 2 subredes de distintas AZs, p. ej. `us-east-1a` y `us-east-1b`, y la subred del Mount Target del EFS debe coincidir con `subnet_id` de tus instancias EC2).

### Paso 3: Escribir los 3 archivos de Terraform en orden estratégico
Intenta escribirlos entendiendo cada bloque (en la **Parte 3** tienes la solución maestra completa para guiarte o comparar):
1. **`variables.tf`:** declara las 8 variables (`region`, `vpc_id`, `subnet_principal_id`, `subnets_alb` como `list(string)`, `ami_id`, `tipo_instancia`, `nombre_llave`, `cantidad_instancias`).
2. **`main.tf` (memoriza el orden en 4 secciones):**
   - **Sección 1 (Seguridad):** Crea los 3 `aws_security_group` vacíos (`sg_alb`, `sg_ec2`, `sg_efs`) y luego sus reglas con `aws_vpc_security_group_ingress_rule` y `aws_vpc_security_group_egress_rule`. *(Hacerlo separado evita errores de dependencia circular entre grupos).*
   - **Sección 2 (EFS):** Crea `aws_efs_file_system` (`encrypted = true`) y `aws_efs_mount_target` en `var.subnet_principal_id` con `sg_efs`.
   - **Sección 3 (ALB):** Crea `aws_lb`, `aws_lb_target_group` (con `health_check`) y `aws_lb_listener` (`forward`).
   - **Sección 4 (Cómputo + Unión):** Crea `aws_instance` (`count = var.cantidad_instancias`, `subnet_id = var.subnet_principal_id`, `depends_on = [aws_efs_mount_target.efs_mt]`, `user_data = <<-EOF ... EOF`) y finalmente `aws_lb_target_group_attachment` (`count = var.cantidad_instancias`).
3. **`outputs.tf`:** declara las 6 salidas usando `[*]` y `length()`.

> [!WARNING]
> **Regla de oro al mezclar Terraform y Bash dentro de `<<-EOF`:**
> En un Heredoc de Terraform, cualquier `${...}` con llaves lo intenta resolver **Terraform** antes de lanzar la instancia. Por eso:
> - Usa `${aws_efs_file_system.efs.id}` **solo** para inyectar el ID de Terraform en `EFS_ID="..."`.
> - Para todas las variables de Linux dentro del script, escríbelas **sin llaves**: `$EFS_ID`, `$IP`, `$HOSTNAME`, `$USUARIO`, `$FECHA`, `$attempt`. Así Terraform no las toca y las evalúa Bash al arrancar la máquina.

### Paso 4: Validar, planificar y desplegar (guardando evidencia)
Ejecuta en PowerShell dentro de `Simulacro-EF1`:
```powershell
terraform init
terraform fmt
terraform validate | Tee-Object -FilePath .\evidencias\validate.txt
terraform plan -out=tfplan | Tee-Object -FilePath .\evidencias\plan.txt
terraform apply "tfplan"
terraform output | Tee-Object -FilePath .\evidencias\outputs.txt
```

### Paso 5: Validar el balanceo y el EFS compartido en el navegador
1. Espera ~60–90 segundos a que termine `cloud-init` y el Target Group marque las 3 instancias como **`healthy`**.
2. Abre en el navegador la URL que arrojó `alb_dns_url` (`http://ef1-cloud-alb-db-....us-east-1.elb.amazonaws.com`).
3. Presiona `Ctrl + F5` varias veces y toma **3 capturas** donde se vean las 3 instancias distintas (`IP` y `Hostname` cambiantes).
4. Haz clic en el enlace `/registro_nodos.txt` (o abre `http://<DNS-DEL-ALB>/registro_nodos.txt`) y verifica que aparezcan **las 3 instancias registradas dentro del mismo archivo compartido de EFS**. Toma captura.

### Paso 6: Extraer los 3 archivos de `cloud-init` (sin error de permisos)
En Amazon Linux, `/var/lib/cloud/instance/user-data.txt` pertenece a `root` con permisos `600` (si usas `scp` directo te dará *Permission denied*). Usa `ssh` con `sudo cat` reemplazando `<RUTA_TU_LLAVE.pem>` y `<IP_PUBLICA_EC2_1>` (tómala de `terraform output`):

```powershell
$KEY = "C:\ruta\a\mi-primera-llaves-db.pem"
$IP  = "<IP_PUBLICA_DE_UNA_INSTANCIA>"

ssh -i $KEY ec2-user@$IP "sudo cat /var/log/cloud-init-output.log" > .\evidencias\cloud-init-output.log
ssh -i $KEY ec2-user@$IP "sudo cat /var/log/cloud-init.log"        > .\evidencias\cloud-init.log
ssh -i $KEY ec2-user@$IP "sudo cat /var/lib/cloud/instance/user-data.txt" > .\evidencias\user-data.txt
```

### Paso 7: Pedirme tu calificación (y luego destruir recursos)
Guarda tus capturas (opcionalmente en `Simulacro-EF1\evidencias\`) y escríbeme aquí: **"Listo, califícame"**.
Revisaré directamente tus archivos `.tf`, tu `terraform.tfstate`, tus logs en `evidencias\` y tus capturas con la rúbrica oficial sobre **50 puntos**. Una vez calificado, ejecutarás `terraform destroy` para no consumir el saldo de tu Learner Lab.

---

## Parte 3: Solución Maestra Completa y Validada

### 1. Archivo `variables.tf`
```hcl
variable "region" {
  description = "Región de AWS donde se desplegará la infraestructura"
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "ID de la VPC existente"
  type        = string
  default     = "vpc-0e98e541547cc6d96"
}

variable "subnet_principal_id" {
  description = "Subred pública donde residirán las instancias EC2 y el Mount Target del EFS"
  type        = string
  default     = "subnet-0898b1ee34ac81200"
}

variable "subnets_alb" {
  description = "Lista de subredes públicas (mínimo 2 AZs) para el Application Load Balancer"
  type        = list(string)
  default = [
    "subnet-0898b1ee34ac81200",
    "subnet-0b2b65eca4fa11174",
    "subnet-0e1e83484610a2481",
    "subnet-08e31cc812c6f1e01",
    "subnet-0ccdf2f46069909a1",
    "subnet-00cc9a233db840a8b"
  ]
}

variable "ami_id" {
  description = "AMI de Amazon Linux para los servidores web"
  type        = string
  default     = "ami-0c230065b91270bc6"
}

variable "tipo_instancia" {
  description = "Tipo de instancia EC2"
  type        = string
  default     = "t2.micro"
}

variable "nombre_llave" {
  description = "Nombre del par de llaves SSH en AWS"
  type        = string
  default     = "mi-primera-llaves-db"
}

variable "cantidad_instancias" {
  description = "Número de instancias EC2 detrás del balanceador"
  type        = number
  default     = 3
}
```

### 2. Archivo `main.tf`
```hcl
provider "aws" {
  region = var.region
}

# =========================================================================
# 1. GRUPOS DE SEGURIDAD (ALB, EC2, EFS)
# =========================================================================

resource "aws_security_group" "sg_alb" {
  name        = "ef1-cloud-sg-alb-db"
  description = "Security Group para el Application Load Balancer"
  vpc_id      = var.vpc_id

  tags = {
    Name = "ef1-cloud-sg-alb-db"
  }
}

resource "aws_security_group" "sg_ec2" {
  name        = "ef1-cloud-sg-ec2-db"
  description = "Security Group para las instancias EC2 web con EFS"
  vpc_id      = var.vpc_id

  tags = {
    Name = "ef1-cloud-sg-ec2-db"
  }
}

resource "aws_security_group" "sg_efs" {
  name        = "ef1-cloud-sg-efs-db"
  description = "Security Group para el sistema de archivos EFS"
  vpc_id      = var.vpc_id

  tags = {
    Name = "ef1-cloud-sg-efs-db"
  }
}

# --- Reglas del SG del ALB ---
resource "aws_vpc_security_group_ingress_rule" "alb_entrada_http" {
  security_group_id = aws_security_group.sg_alb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "alb_salida_http_ec2" {
  security_group_id            = aws_security_group.sg_alb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.sg_ec2.id
}

# --- Reglas del SG de las Instancias EC2 ---
resource "aws_vpc_security_group_ingress_rule" "ec2_entrada_http_desde_alb" {
  security_group_id            = aws_security_group.sg_ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
  referenced_security_group_id = aws_security_group.sg_alb.id
}

resource "aws_vpc_security_group_ingress_rule" "ec2_entrada_ssh" {
  security_group_id = aws_security_group.sg_ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_egress_rule" "ec2_salida_nfs_efs" {
  security_group_id            = aws_security_group.sg_ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.sg_efs.id
}

resource "aws_vpc_security_group_egress_rule" "ec2_salida_internet" {
  security_group_id = aws_security_group.sg_ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# --- Reglas del SG del EFS ---
resource "aws_vpc_security_group_ingress_rule" "efs_entrada_nfs_desde_ec2" {
  security_group_id            = aws_security_group.sg_efs.id
  ip_protocol                  = "tcp"
  from_port                    = 2049
  to_port                      = 2049
  referenced_security_group_id = aws_security_group.sg_ec2.id
}

# =========================================================================
# 2. SISTEMA DE ARCHIVOS COMPARTIDO AMAZON EFS
# =========================================================================

resource "aws_efs_file_system" "efs" {
  creation_token = "ef1-cloud-efs-db"
  encrypted      = true

  tags = {
    Name = "ef1-cloud-efs-db"
  }
}

resource "aws_efs_mount_target" "efs_mt" {
  file_system_id  = aws_efs_file_system.efs.id
  subnet_id       = var.subnet_principal_id
  security_groups = [aws_security_group.sg_efs.id]
}

# =========================================================================
# 3. APPLICATION LOAD BALANCER (ALB + TARGET GROUP + LISTENER)
# =========================================================================

resource "aws_lb" "alb" {
  name               = "ef1-cloud-alb-db"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.sg_alb.id]
  subnets            = var.subnets_alb

  tags = {
    Name = "ef1-cloud-alb-db"
  }
}

resource "aws_lb_target_group" "tg" {
  name                          = "ef1-cloud-tg-db"
  port                          = 80
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "instance"
  vpc_id                        = var.vpc_id
  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = 80
    path                = "/"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }

  tags = {
    Name = "ef1-cloud-tg-db"
  }
}

resource "aws_lb_listener" "listener_http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg.arn
  }
}

# =========================================================================
# 4. INSTANCIAS EC2 + USER DATA (EFS + APACHE) + ATTACHMENT AL TARGET GROUP
# =========================================================================

resource "aws_instance" "web" {
  count                  = var.cantidad_instancias
  ami                    = var.ami_id
  instance_type          = var.tipo_instancia
  key_name               = var.nombre_llave
  subnet_id              = var.subnet_principal_id
  vpc_security_group_ids = [aws_security_group.sg_ec2.id]

  tags = {
    Name = "ef1-cloud-ec2-db-${count.index + 1}"
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail

    EFS_ID="${aws_efs_file_system.efs.id}"

    echo "[PASO 1] Instalando utilidades EFS y servidor web Apache..."
    if command -v dnf >/dev/null 2>&1; then
      dnf install -y amazon-efs-utils httpd
    else
      yum install -y amazon-efs-utils httpd
    fi

    echo "[PASO 2] Montando sistema de archivos compartido EFS ($EFS_ID) con TLS..."
    mkdir -p /mnt/efs
    for attempt in $(seq 1 12); do
      if mountpoint -q /mnt/efs; then
        break
      fi
      if mount -t efs -o tls "$EFS_ID":/ /mnt/efs; then
        break
      fi
      echo "Reintentando montaje EFS (intento $attempt/12)..."
      sleep 10
    done
    mountpoint -q /mnt/efs
    printf '%s\n' "$EFS_ID:/ /mnt/efs efs _netdev,tls 0 0" >> /etc/fstab
    df -hT /mnt/efs

    echo "[PASO 3] Capturando metadatos de la instancia y registrando en EFS compartido..."
    IP=$(hostname -I | awk '{print $1}')
    USUARIO=$(whoami)
    HOSTNAME=$(hostname)
    FECHA=$(date +"%Y-%m-%d %H:%M:%S")

    printf '%s\n' "Nodo: $HOSTNAME | IP: $IP | EFS: $EFS_ID | Fecha: $FECHA" >> /mnt/efs/registro_nodos.txt
    chmod 644 /mnt/efs/registro_nodos.txt
    ln -sf /mnt/efs/registro_nodos.txt /var/www/html/registro_nodos.txt

    echo "[PASO 4] Generando pagina web dinamica e iniciando servicio Apache..."
    cat > /var/www/html/index.html <<HTML
    <!DOCTYPE html>
    <html lang="es">
    <head>
      <meta charset="UTF-8">
      <title>EF1 Cloud Computing - Diego Borja</title>
      <style>
        body { font-family: system-ui, sans-serif; background: #0f172a; color: #f8fafc; display: flex; justify-content: center; align-items: center; min-height: 100vh; margin: 0; }
        .card { background: #1e293b; border: 1px solid #334155; border-radius: 16px; padding: 28px; max-width: 560px; width: 100%; box-shadow: 0 15px 35px rgba(0,0,0,0.4); }
        h1 { margin-top: 0; color: #38bdf8; font-size: 1.45rem; }
        .tag { display: inline-block; background: #065f46; color: #6ee7b7; padding: 4px 12px; border-radius: 999px; font-size: 0.78rem; font-weight: 700; margin-bottom: 12px; }
        .row { background: #0f172a; border-left: 4px solid #38bdf8; padding: 10px 14px; border-radius: 8px; margin-bottom: 10px; }
        .label { font-size: 0.75rem; color: #94a3b8; text-transform: uppercase; }
        .val { font-size: 1rem; font-weight: 600; margin-top: 2px; }
        a { color: #6ee7b7; }
      </style>
    </head>
    <body>
      <div class="card">
        <span class="tag">Evaluacion Sumativa Final I - Terraform IaC</span>
        <h1>Plataforma Web ALB + EC2 + EFS</h1>
        <div class="row"><div class="label">Estudiante</div><div class="val">Diego Borja</div></div>
        <div class="row"><div class="label">Hostname de Instancia</div><div class="val">$HOSTNAME</div></div>
        <div class="row"><div class="label">Direccion IP Privada</div><div class="val">$IP</div></div>
        <div class="row"><div class="label">EFS Compartido Montado (/mnt/efs)</div><div class="val">$EFS_ID</div></div>
        <div class="row"><div class="label">Usuario / Fecha Despliegue</div><div class="val">$USUARIO | $FECHA</div></div>
        <p style="font-size:0.9rem; margin-top:14px;">Ver bitacora compartida en EFS: <a href="/registro_nodos.txt">/registro_nodos.txt</a></p>
      </div>
    </body>
    </html>
    HTML

    systemctl enable httpd
    systemctl start httpd
    echo "[COMPLETADO] Instancia $HOSTNAME lista y sirviendo en puerto 80."
  EOF

  user_data_replace_on_change = true
  depends_on                  = [aws_efs_mount_target.efs_mt]
}

resource "aws_lb_target_group_attachment" "tg_attachment" {
  count            = var.cantidad_instancias
  target_group_arn = aws_lb_target_group.tg.arn
  target_id        = aws_instance.web[count.index].id
  port             = 80
}
```

### 3. Archivo `outputs.tf`
```hcl
output "alb_dns_url" {
  description = "URL pública del Application Load Balancer"
  value       = "http://${aws_lb.alb.dns_name}"
}

output "efs_id" {
  description = "ID del sistema de archivos Amazon EFS"
  value       = aws_efs_file_system.efs.id
}

output "efs_dns_name" {
  description = "DNS del sistema de archivos Amazon EFS"
  value       = aws_efs_file_system.efs.dns_name
}

output "instancias_ids" {
  description = "IDs de las instancias EC2 desplegadas"
  value       = aws_instance.web[*].id
}

output "instancias_ips_publicas" {
  description = "IPs públicas de las instancias EC2 (para acceso SSH y extracción de logs)"
  value       = aws_instance.web[*].public_ip
}

output "cantidad_instancias_creadas" {
  description = "Total de instancias EC2 creadas"
  value       = length(aws_instance.web)
}
```

---

### Anexo Rápido: ¿Y si agrega un nodo administrativo Windows (Taller 8)?
Si en algún literal extra el profesor pide levantar además una instancia **Windows Server** en otro archivo `.tf` (como en [instancia-windows.tf](file:///C:/Users/Diego/OneDrive/Resources/Computación%20Grid%20&%20Cloud/Resources/taller8-ec2/instancia-windows.tf)), recuerda que lo único que cambia frente a Linux es:
- **Puerto de entrada del Security Group:** `TCP 3389` (**RDP** - Remote Desktop Protocol) en lugar de `TCP 22` (SSH).
- **AMI de Windows Server** (`ami-0b16ced290e00a1a3` o la AMI Windows Server Base vigente en consola) con `instance_type = "t3.medium"` o `"t3.large"` (Windows requiere más RAM que `t2.micro`) y `vpc_security_group_ids = [aws_security_group.sg_windows.id]`.
