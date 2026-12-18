# Terraform S3 backend — supply values via CLI flags at init:
#   terraform init -reconfigure \
#     -backend-config="bucket=<your-bucket>" \
#     -backend-config="key=shared-base-layer/terraform.tfstate" \
#     # ^ service repos' default shared_state.key expects exactly this path —
#     #   see this repo's README/CLAUDE.md before changing it.
#     -backend-config="region=ca-central-1" \
#     -backend-config="dynamodb_table=<your-lock-table>" \
#     -backend-config="encrypt=true"

terraform {
  backend "s3" {}
}
