// S3 backend configuration for bootstrap orchestration.
// Update values and run: terraform init -reconfigure -migrate-state

terraform {
  backend "s3" {
    bucket         = "platform-infrastructure-terraform-state"
    key            = "platform-infrastructure/bootstrap.tfstate"
    region         = "ca-central-1"
    dynamodb_table = "platform-infrastructure-terraform-locks"
    encrypt        = true
  }
}
