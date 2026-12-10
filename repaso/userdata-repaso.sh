#!/bin/bash
set -euo pipefail

EFS_ID="${efs_id}"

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
    body {
      align-items: center;
      background: #0f172a;
      color: #f8fafc;
      display: flex;
      font-family: system-ui, sans-serif;
      justify-content: center;
      margin: 0;
      min-height: 100vh;
    }
    .card {
      background: #1e293b;
      border: 1px solid #334155;
      border-radius: 16px;
      box-shadow: 0 15px 35px rgba(0, 0, 0, 0.4);
      max-width: 560px;
      padding: 28px;
      width: 100%;
    }
    h1 {
      color: #38bdf8;
      font-size: 1.45rem;
      margin-top: 0;
    }
    .tag {
      background: #065f46;
      border-radius: 999px;
      color: #6ee7b7;
      display: inline-block;
      font-size: 0.78rem;
      font-weight: 700;
      margin-bottom: 12px;
      padding: 4px 12px;
    }
    .row {
      background: #0f172a;
      border-left: 4px solid #38bdf8;
      border-radius: 8px;
      margin-bottom: 10px;
      padding: 10px 14px;
    }
    .label {
      color: #94a3b8;
      font-size: 0.75rem;
      text-transform: uppercase;
    }
    .val {
      font-size: 1rem;
      font-weight: 600;
      margin-top: 2px;
    }
    a {
      color: #6ee7b7;
    }
  </style>
</head>
<body>
  <div class="card">
    <span class="tag">Evaluacion Sumativa Final I - Terraform IaC</span>
    <h1>Plataforma Web ALB + EC2 + EFS</h1>
    <div class="row">
      <div class="label">Estudiante</div>
      <div class="val">Diego Borja</div>
    </div>
    <div class="row">
      <div class="label">Hostname de Instancia</div>
      <div class="val">$HOSTNAME</div>
    </div>
    <div class="row">
      <div class="label">Direccion IP Privada</div>
      <div class="val">$IP</div>
    </div>
    <div class="row">
      <div class="label">EFS Compartido Montado (/mnt/efs)</div>
      <div class="val">$EFS_ID</div>
    </div>
    <div class="row">
      <div class="label">Usuario / Fecha Despliegue</div>
      <div class="val">$USUARIO | $FECHA</div>
    </div>
    <p style="font-size: 0.9rem; margin-top: 14px;">
      Ver bitacora compartida en EFS:
      <a href="/registro_nodos.txt">/registro_nodos.txt</a>
    </p>
  </div>
</body>
</html>
HTML

systemctl enable httpd
systemctl start httpd
echo "[COMPLETADO] Instancia $HOSTNAME lista y sirviendo en puerto 80."