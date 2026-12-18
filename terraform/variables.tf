# ═══════════════════════════════════════════════════════════════════════
# Variables — platform-infrastructure
# ═══════════════════════════════════════════════════════════════════════

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ca-central-1"
}

variable "environment" {
  description = "Deployment environment (e.g., staging, beta, prod)"
  type        = string
  default     = "beta"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "platform-infrastructure"
}

# --- Networking ---
variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.0.0.0/20"
}

variable "public_2b_cidr" {
  type    = string
  default = "10.0.16.0/24"
}

variable "private_2a_cidr" {
  type    = string
  default = "10.0.144.0/20"
}

variable "private_2b_cidr" {
  type    = string
  default = "10.0.160.0/20"
}


variable "path_base" {
  description = "API path base for ALB routing (e.g., /myproject-beta/api)"
  type        = string
  default     = ""
}



# --- Shared Aurora cluster ---
variable "aurora_engine_version" {
  type    = string
  default = "16.4"
}

variable "aurora_instance_class" {
  type    = string
  default = "db.t4g.medium"
}

variable "aurora_instance_count" {
  type    = number
  default = 2
}

variable "aurora_database_name" {
  type    = string
  default = "shared"
}

variable "aurora_username" {
  type      = string
  default   = "postgres"
  sensitive = true
}

variable "aurora_backup_retention_period" {
  type    = number
  default = 7
}

variable "aurora_deletion_protection" {
  type    = bool
  default = true
}

# --- Shared S3 bucket ---
variable "shared_bucket_name" {
  description = "Defaults to \"{project_name}-shared\" when left empty"
  type        = string
  default     = ""
}

