# Sample environments map for bootstrap_orchestration
# Replace values with your account-specific names/regions.

environments = {
  staging = {
    tf_state_key           = "platform-infrastructure/staging.tfstate"
    aws_region             = "ca-central-1"
    s3_bucket_frontend     = ""
    project_name           = "platform-infrastructure"
    vpc_cidr               = "10.0.0.0/16"
    public_subnet_cidr     = "10.0.0.0/20"
    private_subnet_cidr    = "10.0.128.0/20"
    private_2a_cidr        = "10.0.144.0/20"
    private_2b_cidr        = "10.0.160.0/20"
    private_app_2a_cidr    = "10.0.176.0/20"
    private_app_2b_cidr    = "10.0.192.0/20"
    path_base              = "/platform-infrastructure-staging/api"
    public_2b_cidr         = "10.0.16.0/24"
  }

  beta = {
    tf_state_key           = "platform-infrastructure/beta.tfstate"
    aws_region             = "ca-central-1"
    s3_bucket_frontend     = ""
    project_name           = "platform-infrastructure"
    vpc_cidr               = "10.0.0.0/16"
    public_subnet_cidr     = "10.0.0.0/20"
    private_subnet_cidr    = "10.0.128.0/20"
    private_2a_cidr        = "10.0.144.0/20"
    private_2b_cidr        = "10.0.160.0/20"
    private_app_2a_cidr    = "10.0.176.0/20"
    private_app_2b_cidr    = "10.0.192.0/20"
    path_base              = "/platform-infrastructure-beta/api"
    public_2b_cidr         = "10.0.16.0/24"
  }

  prod = {
    tf_state_key           = "platform-infrastructure/prod.tfstate"
    aws_region             = "ca-central-1"
    s3_bucket_frontend     = ""
    project_name           = "platform-infrastructure"
    vpc_cidr               = "10.0.0.0/16"
    public_subnet_cidr     = "10.0.0.0/20"
    private_subnet_cidr    = "10.0.128.0/20"
    private_2a_cidr        = "10.0.144.0/20"
    private_2b_cidr        = "10.0.160.0/20"
    private_app_2a_cidr    = "10.0.176.0/20"
    private_app_2b_cidr    = "10.0.192.0/20"
    path_base              = "/platform-infrastructure-prod/api"
    public_2b_cidr         = "10.0.16.0/24"
  }

}
