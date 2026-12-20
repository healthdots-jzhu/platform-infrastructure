terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ─── Data Sources ─────────────────────────────────────────────────────
data "aws_caller_identity" "current" {}
data "aws_availability_zones" "available" { state = "available" }

locals {
  az_a = data.aws_availability_zones.available.names[0]
  az_b = data.aws_availability_zones.available.names[1]
  name_prefix = "${var.project_name}-${var.environment}"
}


# ═══════════════════════════════════════════════════════════════════════
# VPC & Networking
# ═══════════════════════════════════════════════════════════════════════
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${local.name_prefix}-vpc" }

  lifecycle { prevent_destroy = true }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${local.name_prefix}-igw" }
}

# --- Public Subnets ---
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = local.az_a
  map_public_ip_on_launch = true
  tags                    = { Name = "${local.name_prefix}-public-a" }

  lifecycle { prevent_destroy = true }
}

resource "aws_subnet" "public_2b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_2b_cidr
  availability_zone       = local.az_b
  map_public_ip_on_launch = true
  tags                    = { Name = "${local.name_prefix}-public-b" }

  lifecycle { prevent_destroy = true }
}

# --- Private Subnets (for RDS) ---
resource "aws_subnet" "private_2a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_2a_cidr
  availability_zone = local.az_a
  tags              = { Name = "${local.name_prefix}-private-2a" }

  lifecycle { prevent_destroy = true }
}

resource "aws_subnet" "private_2b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_2b_cidr
  availability_zone = local.az_b
  tags              = { Name = "${local.name_prefix}-private-2b" }

  lifecycle { prevent_destroy = true }
}

# --- Route Tables ---
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${local.name_prefix}-public-rt" }
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_2b" {
  subnet_id      = aws_subnet.public_2b.id
  route_table_id = aws_route_table.public.id
}

locals {
  vpc_id             = aws_vpc.main.id
  public_subnet_ids  = [aws_subnet.public.id, aws_subnet.public_2b.id]
  private_subnet_ids = [aws_subnet.private_2a.id, aws_subnet.private_2b.id]
}

# ═══════════════════════════════════════════════════════════════════════
# Security Groups
# ═══════════════════════════════════════════════════════════════════════



# ═══════════════════════════════════════════════════════════════════════
# KMS Key
# ═══════════════════════════════════════════════════════════════════════
resource "aws_kms_key" "main" {
  description             = "${local.name_prefix} encryption key"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = { Name = "${local.name_prefix}-kms" }

  lifecycle { prevent_destroy = true }
}

resource "aws_kms_alias" "main" {
  name          = "alias/${local.name_prefix}"
  target_key_id = aws_kms_key.main.key_id
}

locals {
  kms_key_arn = aws_kms_key.main.arn
}

# ═══════════════════════════════════════════════════════════════════════
# GitHub OIDC provider (account-wide — exactly one per account)
# ═══════════════════════════════════════════════════════════════════════
# AWS allows only one `token.actions.githubusercontent.com` provider per
# account. This resource is meant to be applied exactly once, by the shared
# base layer. If one already exists (created by hand in the console before
# this was adopted), either `terraform import` it into this resource address
# or remove this block and read the existing provider's ARN with a
# `data "aws_iam_openid_connect_provider"` lookup instead.
data "tls_certificate" "github_actions" {
  url = "https://token.actions.githubusercontent.com"
}

resource "aws_iam_openid_connect_provider" "github_actions" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.github_actions.certificates[0].sha1_fingerprint]

  tags = { Name = "${var.project_name}-github-actions-oidc" }

  lifecycle { prevent_destroy = true }
}

locals {
  oidc_provider_arn = aws_iam_openid_connect_provider.github_actions.arn
}

# ═══════════════════════════════════════════════════════════════════════
# Shared S3 bucket (prefix-per-service, not a bucket-per-service)
# ═══════════════════════════════════════════════════════════════════════
# ═══════════════════════════════════════════════════════════════════════
# Shared EventBridge bus — every service publishes here; each consuming
# service creates its own queue and rule on it (service_on_shared_layer).
# ═══════════════════════════════════════════════════════════════════════
resource "aws_cloudwatch_event_bus" "shared" {
  name = "healthdots-platform"

  tags = { Name = "healthdots-platform" }

  lifecycle { prevent_destroy = true }
}

resource "aws_s3_bucket" "shared" {
  bucket = var.shared_bucket_name != "" ? var.shared_bucket_name : "${var.project_name}-shared"

  tags = { Name = "${local.name_prefix}-shared-bucket" }

  lifecycle { prevent_destroy = true }
}

resource "aws_s3_bucket_versioning" "shared" {
  bucket = aws_s3_bucket.shared.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "shared" {
  bucket = aws_s3_bucket.shared.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = local.kms_key_arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "shared" {
  bucket                  = aws_s3_bucket.shared.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

locals {
  shared_bucket_name = aws_s3_bucket.shared.id
}

# ═══════════════════════════════════════════════════════════════════════
# Aurora PostgreSQL cluster (shared by every service on this base layer)
# ═══════════════════════════════════════════════════════════════════════
# Each service gets its own logical database/schema and its own credentials
# inside this cluster (see the per-service Terraform's service_db.tf) rather
# than its own RDS instance. The cluster's security group is CIDR-based below
# because, at the time this layer is applied, no service's own security group
# exists yet to reference — a service MAY additionally tighten this with its
# own `aws_security_group_rule` referencing `aurora_security_group_id`.
resource "aws_db_subnet_group" "aurora" {
  name_prefix = "${local.name_prefix}-aurora-"
  subnet_ids  = local.private_subnet_ids

  tags = { Name = "${local.name_prefix}-aurora-subnet-group" }

  lifecycle { prevent_destroy = true }
}

resource "aws_security_group" "aurora" {
  name_prefix = "${local.name_prefix}-aurora-"
  vpc_id      = local.vpc_id
  description = "Shared Aurora PostgreSQL cluster"

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = [var.private_2a_cidr, var.private_2b_cidr]
    description = "PostgreSQL from this account's private subnets"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${local.name_prefix}-aurora-sg" }
}

resource "aws_rds_cluster" "shared" {
  cluster_identifier           = "${local.name_prefix}-aurora"
  engine                       = "aurora-postgresql"
  engine_version               = var.aurora_engine_version
  database_name                = var.aurora_database_name
  master_username              = var.aurora_username
  manage_master_user_password  = true
  db_subnet_group_name         = aws_db_subnet_group.aurora.name
  vpc_security_group_ids       = [aws_security_group.aurora.id]
  storage_encrypted            = true
  kms_key_id                   = local.kms_key_arn
  backup_retention_period      = var.aurora_backup_retention_period
  deletion_protection          = var.aurora_deletion_protection
  skip_final_snapshot          = !var.aurora_deletion_protection

  tags = { Name = "${local.name_prefix}-aurora-cluster" }

  lifecycle { prevent_destroy = true }
}

resource "aws_rds_cluster_instance" "shared" {
  count              = var.aurora_instance_count
  identifier_prefix  = "${local.name_prefix}-aurora-"
  cluster_identifier = aws_rds_cluster.shared.id
  instance_class     = var.aurora_instance_class
  engine             = aws_rds_cluster.shared.engine
  engine_version     = aws_rds_cluster.shared.engine_version

  tags = { Name = "${local.name_prefix}-aurora-${count.index}" }
}

locals {
  aurora_cluster_endpoint  = aws_rds_cluster.shared.endpoint
  aurora_cluster_port      = aws_rds_cluster.shared.port
  aurora_master_secret_arn = aws_rds_cluster.shared.master_user_secret[0].secret_arn
  aurora_security_group_id = aws_security_group.aurora.id
}




