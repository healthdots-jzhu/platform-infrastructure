# ═══════════════════════════════════════════════════════════════════════
# Outputs — platform-infrastructure
# ═══════════════════════════════════════════════════════════════════════

output "vpc_id" {
  value = local.vpc_id
}

output "public_subnet_ids" {
  value = local.public_subnet_ids
}

output "private_subnet_ids" {
  value = local.private_subnet_ids
}

output "kms_key_arn" {
  value = local.kms_key_arn
}

output "oidc_provider_arn" {
  value = local.oidc_provider_arn
}

output "shared_bucket_name" {
  value = local.shared_bucket_name
}

output "aurora_cluster_endpoint" {
  value = local.aurora_cluster_endpoint
}

output "aurora_cluster_port" {
  value = local.aurora_cluster_port
}

output "aurora_master_secret_arn" {
  value     = local.aurora_master_secret_arn
  sensitive = true
}

output "aurora_security_group_id" {
  value = local.aurora_security_group_id
}




