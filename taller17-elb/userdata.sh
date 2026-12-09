#!/bin/bash
# Declarar variables
IP=$(hostname -I | awk '{print $1}')
USUARIO=$(whoami)
HOSTNAME=$(hostname)
FECHA=$(date +"%Y-%m-%d %H:%M:%S")

# Instalar y configurar Apache
yum update -y
yum install httpd -y
systemctl start httpd
systemctl enable httpd

# Crear la página web
cat > /var/www/html/index.html <<EOF
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ELB con Terraform - Cloud Computing</title>
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
            font-family: 'Segoe UI', system-ui, -apple-system, sans-serif;
            background: radial-gradient(circle at top left, #2e1065 0%, #1e1b4b 45%, #0f172a 100%);
            color: #f8fafc;
            min-height: 100vh;
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            padding: 24px;
        }
        .card {
            background: rgba(30, 27, 75, 0.85);
            backdrop-filter: blur(10px);
            width: 100%;
            max-width: 580px;
            border-radius: 20px;
            border: 1px solid rgba(167, 139, 250, 0.3);
            box-shadow: 0 20px 45px rgba(0, 0, 0, 0.45);
            overflow: hidden;
        }
        .header {
            background: linear-gradient(135deg, #5c4ee5 0%, #7b42bc 100%);
            padding: 28px 30px;
            text-align: center;
        }
        .badge {
            display: inline-block;
            background-color: rgba(16, 185, 129, 0.2);
            color: #6ee7b7;
            border: 1px solid #10b981;
            font-size: 0.78rem;
            font-weight: 700;
            letter-spacing: 1px;
            text-transform: uppercase;
            padding: 5px 14px;
            border-radius: 999px;
            margin-bottom: 12px;
        }
        .header h1 {
            font-size: 1.6rem;
            font-weight: 700;
            color: #ffffff;
            margin-bottom: 6px;
        }
        .subtitle {
            font-size: 0.92rem;
            color: #e9d5ff;
        }
        .content {
            padding: 26px 30px;
        }
        .info-banner {
            background: rgba(123, 66, 188, 0.22);
            border: 1px solid rgba(196, 181, 253, 0.35);
            border-radius: 12px;
            padding: 14px 16px;
            margin-bottom: 18px;
            display: flex;
            flex-direction: column;
            gap: 6px;
            font-size: 0.94rem;
        }
        .info-banner strong {
            color: #c4b5fd;
        }
        .grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
            gap: 12px;
        }
        .item {
            background: rgba(15, 23, 42, 0.65);
            border-left: 4px solid #10b981;
            border-radius: 10px;
            padding: 14px 16px;
        }
        .item .label {
            display: block;
            font-size: 0.75rem;
            text-transform: uppercase;
            letter-spacing: 0.8px;
            color: #94a3b8;
            margin-bottom: 5px;
        }
        .item .value {
            font-size: 0.98rem;
            font-weight: 600;
            color: #f1f5f9;
            word-break: break-all;
        }
        footer {
            margin-top: 24px;
            text-align: center;
            font-size: 0.9em;
            color: #cbd5e1;
            line-height: 1.6;
        }
        .super-pro {
            color: #34d399;
            font-weight: bold;
        }
    </style>
</head>
<body>
    <div class="card">
        <div class="header">
            <span class="badge">Desplegado desde Terraform (IaC)</span>
            <h1>ELB - Elastic Load Balancing</h1>
            <p class="subtitle">Infraestructura aprovisionada automáticamente en AWS</p>
        </div>
        <div class="content">
            <div class="info-banner">
                <p><strong>Asignatura:</strong> Cloud Computing</p>
                <p><strong>Herramienta:</strong> Terraform + EC2 User Data + Elastic Load Balancer</p>
            </div>
            <div class="grid">
                <div class="item">
                    <span class="label">Dirección IP</span>
                    <span class="value">$IP</span>
                </div>
                <div class="item">
                    <span class="label">Usuario</span>
                    <span class="value">$USUARIO</span>
                </div>
                <div class="item">
                    <span class="label">Hostname</span>
                    <span class="value">$HOSTNAME</span>
                </div>
                <div class="item">
                    <span class="label">Fecha de Despliegue</span>
                    <span class="value">$FECHA</span>
                </div>
            </div>
        </div>
    </div>
    <footer>
        Desarrollado por <span class="super-pro">Diego Borja</span><br>
        © 2026 Universidad Central del Ecuador (UCE)
    </footer>
</body>
</html>
EOF