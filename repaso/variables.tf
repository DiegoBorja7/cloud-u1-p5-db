# Region donde se desplegarán los recursos
variable "region" {
  description = "the AWS region"
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "ID de la VPC existente"
  type        = string
  default     = "vpc-0e98e541547cc6d96"
}

variable "subnet_id" {
  description = "Subnet existente de las instancias y del mount target EFS"
  type        = list(string)
  default     = ["subnet-0898b1ee34ac81200", "subnet-0b2b65eca4fa11174", "subnet-0e1e83484610a2481", "subnet-08e31cc812c6f1e01", "subnet-0ccdf2f46069909a1", "subnet-00cc9a233db840a8b"]
}

variable "ami_id" {
  description = "AMI de Amazon Linux para los servidores web"
  type        = string
  default     = "ami-0c230065b91270bc6" # Amazon Linux
}

variable "tipo_instancia" {
  description = "Tipo de Instancia EC2"
  type        = string
  default     = "t2.micro" # Tipo de instancia
}

variable "nombre_llave" {
  description = "Nombre del par de llaves SSH en AWS"
  type        = string
  default     = "mi-primera-llaves-db"
}

variable "cantidad_instancia" {
  description = "Número de instancias EC2 detrás del balanceador"
  type        = number
  default     = 2
}