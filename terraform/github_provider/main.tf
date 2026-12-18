locals {
  envs = var.environments
}

resource "github_repository_environment" "env" {
  for_each    = local.envs
  repository  = var.repository
  environment = each.key
}


resource "github_actions_environment_variable" "tf_state_key_env" {
  for_each      = { for k, v in local.envs : k => v if v.tf_state_key != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "TF_STATE_KEY"
  value         = each.value.tf_state_key
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "aws_region_env" {
  for_each      = { for k, v in local.envs : k => v if v.aws_region != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "AWS_REGION"
  value         = each.value.aws_region
  depends_on    = [github_repository_environment.env]
}


resource "github_actions_environment_variable" "project_name_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "project_name", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PROJECT_NAME"
  value         = each.value.project_name
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "vpc_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "vpc_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "VPC_CIDR"
  value         = each.value.vpc_cidr
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "public_subnet_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "public_subnet_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PUBLIC_SUBNET_CIDR"
  value         = each.value.public_subnet_cidr
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "public_2b_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "public_2b_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PUBLIC_2B_CIDR"
  value         = each.value.public_2b_cidr
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "private_subnet_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "private_subnet_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PRIVATE_SUBNET_CIDR"
  value         = each.value.private_subnet_cidr
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "private_2a_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "private_2a_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PRIVATE_2A_CIDR"
  value         = each.value.private_2a_cidr
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "private_2b_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "private_2b_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PRIVATE_2B_CIDR"
  value         = each.value.private_2b_cidr
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "private_app_2a_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "private_app_2a_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PRIVATE_APP_2A_CIDR"
  value         = each.value.private_app_2a_cidr
  depends_on    = [github_repository_environment.env]
}

resource "github_actions_environment_variable" "private_app_2b_cidr_env" {
  for_each      = { for k, v in local.envs : k => v if lookup(v, "private_app_2b_cidr", "") != "" }
  repository    = var.repository
  environment   = each.key
  variable_name = "PRIVATE_APP_2B_CIDR"
  value         = each.value.private_app_2b_cidr
  depends_on    = [github_repository_environment.env]
}





# Repository-level shared variables
resource "github_actions_variable" "tf_state_bucket_repo" {
  count         = var.tf_state_bucket != "" ? 1 : 0
  repository    = var.repository
  variable_name = "TF_STATE_BUCKET"
  value         = var.tf_state_bucket
}

resource "github_actions_variable" "tf_state_dynamodb_table_repo" {
  count         = var.tf_state_dynamodb_table != "" ? 1 : 0
  repository    = var.repository
  variable_name = "TF_STATE_DYNAMODB_TABLE"
  value         = var.tf_state_dynamodb_table
}

resource "github_actions_secret" "repo_aws_role_arn" {
  count           = var.create_repo_aws_role_secret ? 1 : 0
  repository      = var.repository
  secret_name     = "CI_AWS_ROLE_ARN"
  plaintext_value = var.aws_role_arn
}
