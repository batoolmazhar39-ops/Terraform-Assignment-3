
variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "db_username" {
  description = "MySQL database username"
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "MySQL database password"
  type        = string
  sensitive   = true
}
