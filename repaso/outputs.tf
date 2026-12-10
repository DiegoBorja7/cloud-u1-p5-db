output "alb_dns_url" {
  description = "URL pública del Application Load Balancer"
  value       = "http://${aws_lb.mi-alb.dns_name}"
}

output "efs_id" {
  description = "ID del sistema de archivos Amazon EFS"
  value       = aws_efs_file_system.efs.id
}

output "efs_dns_name" {
  description = "DNS del sistema de archivos Amazon EFS"
  value       = aws_efs_file_system.efs.dns_name
}

output "ids_intancias" {
  description = "IDs de las instancias creadas"
  value       = aws_instance.mi-instancia-repaso[*].id
}

output "cantidad_instancias" {
  description = "Cantidad de instancias creadas"
  value       = length(aws_instance.mi-instancia-repaso)
}

output "ip_publica_instancias" {
  description = "IPs publicas de las instancias creadas"
  value       = aws_instance.mi-instancia-repaso[*].public_ip
}

output "zonas_disponiblidad" {
  description = "Zonas de disponibilidad de las instancias creadas"
  value       = aws_instance.mi-instancia-repaso[*].availability_zone
}