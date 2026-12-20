# platform-infrastructure

The shared, account-wide AWS base layer for HealthDots-built services. This repo
is applied **once per account/environment**, by a human — never by a
service's own CI pipeline — and its outputs are what every service repo built
from the `dotnet-service` Backstage template reads instead of creating its own
copy of the same things.

## Why this is a separate repo

Several services share a small set of expensive, high-blast-radius resources:
one VPC, one Aurora PostgreSQL cluster, one S3 bucket (with a folder prefix
per service, not a bucket per service), one KMS key, and the account's single
GitHub Actions OIDC identity provider (AWS allows exactly one of those per
account). None of these belong inside any one service's repo — a service
that happened to create the VPC would look like it owns something every
other service also depends on, and the base layer changes rarely enough, and
carries enough risk, to deserve its own review and its own Terraform state.

See [`docs/adr/0001-shared-base-layer.md`](docs/adr/0001-shared-base-layer.md)
for the fuller reasoning (recorded as an ADR per the convention the service
repos use), and this repo's [`CLAUDE.md`](CLAUDE.md) for the technical
contract between this layer and the services built on it.

## How this content is generated

This repo's `terraform/` directory is **generated**, not hand-written. The
generator is
[`healthdots-jzhu/terraform-builder`](https://github.com/healthdots-jzhu/terraform-builder),
run with `deployment_topology: shared_base_layer`
(see that repo's `examples/shared-base-layer.yaml` and its README's
"Deployment Topologies" section). To regenerate after a terraform-builder
upgrade:

```bash
git clone https://github.com/healthdots-jzhu/terraform-builder
cd terraform-builder && pip install -e ".[dev]"
terraform-builder generate -c /path/to/this-repo/terraform-builder.yaml
```

`terraform-builder.yaml` (committed at the repo root) is the config that
produced the current `terraform/` tree — it's the source of truth for *how*
this repo was generated; the rendered `.tf` files are the source of truth
for *what's actually deployed*.

## Who depends on this repo

Every service generated from the
[`dotnet-service` Backstage template](https://github.com/healthdots-jzhu/group-member-enrollment/tree/main/backstage-templates/dotnet-service)
points its own `terraform/` at this repo's state via a
`terraform_remote_state` data source, reading `vpc_id`, `aurora_cluster_endpoint`,
`kms_key_arn`, `oidc_provider_arn`, and the rest of the [Outputs](#outputs)
below. **If you're picking up one of those service repos and wondering where
its VPC or database cluster is defined: it's here, not there.** Clone this
repo too before you touch a service's `terraform/` folder.

No service has been generated from that template yet. The three existing
services in `group-member-enrollment`
([group-service](https://github.com/healthdots-jzhu/group-member-enrollment/tree/main/services/group-service),
[policy-rating-service](https://github.com/healthdots-jzhu/group-member-enrollment/tree/main/services/policy-rating-service),
[enrollment-service](https://github.com/healthdots-jzhu/group-member-enrollment/tree/main/services/enrollment-service))
predate it and have no Terraform of their own yet, so they don't read this
repo's state today.

## Apply order

A service's Terraform will fail at `plan` time (cleanly, with a clear "no
such output" error) if this layer hasn't been applied yet — see the
`terraform_remote_state` lookup in the service's `main.tf`. So:

1. **This repo, once per account/environment** — workflows `0.1` (state
   backend), `0.2` (CI OIDC role), then `1` (apply the shared layer itself).
2. **Each service repo, as it's created** — its own `terraform/` reads this
   repo's outputs.

## Outputs

| Output | Used by services for |
|---|---|
| `vpc_id`, `public_subnet_ids`, `private_subnet_ids` | ECS tasks, ALB, security groups |
| `aurora_cluster_endpoint`, `aurora_cluster_port` | `ConnectionStrings__Postgres` |
| `aurora_master_secret_arn` | one-time per-service database/schema bootstrap (see Known gaps) |
| `aurora_security_group_id` | each service adds its own ingress rule here, narrowing the base layer's broader subnet-CIDR rule |
| `kms_key_arn` | encrypting each service's own secrets |
| `oidc_provider_arn` | each service's `ci_aws_oidc` deploy role trust policy |
| `shared_bucket_name` | any service that needs object storage, under its own prefix |
| `event_bus_name`, `event_bus_arn` | the shared EventBridge bus (`healthdots-platform`): services publish to it, and each consuming service creates its own SQS queue and rule on it (terraform-builder's `events:` setting) |

## Known gaps

- **Per-service database bootstrap runs from each service, not here.** This
  layer creates the Aurora cluster; Terraform doesn't run `CREATE
  DATABASE`/`CREATE ROLE` (the cluster is in private subnets and CI uses
  GitHub-hosted runners, which have no path to it). Each service generated
  from the `dotnet-service` template does it itself: a one-off ECS task,
  started by its `1.1-bootstrap-service-db` workflow, runs psql inside the
  VPC with the master secret above and creates that environment's login and
  database (`<service_db_name>_<env>`).
- **No multi-account/multi-environment split yet.** This repo currently
  models one environment. If `staging`/`prod` need separate accounts or
  separate VPCs later, the move is a folder-per-environment layout calling
  the same generated modules with different `.tfvars` — not done here, since
  there's only one environment to support today.

## Getting Started

### 1. Provision the Terraform backend (once)

Run workflow **0.1** to create this repo's own S3 state bucket and DynamoDB
lock table. Use state key `shared-base-layer/terraform.tfstate` — every
service's default `shared_state.key` expects exactly this path (see
`terraform-builder`'s `SharedStateConfig`). Name the bucket
`platform-infrastructure-terraform-state-beta`, or change `shared_state.bucket`
in the `dotnet-service` template's `terraform-builder.yaml` (and regenerate)
to match whatever name you use — services read this layer's state from that
bucket.

### 2. Set up the GitHub OIDC deploy role (once)

Run workflow **0.2**. Unlike a per-service repo, this one *creates* the
account's OIDC provider itself (`terraform/main.tf`'s
`aws_iam_openid_connect_provider.github_actions` — see the comment there:
AWS allows exactly one per account), so this is the first place it's ever
applied.

### 3. Deploy

Run workflow **1** to plan and apply. Expect this to take longer than a
service's own apply — an Aurora cluster takes several minutes to come up.

## Terraform Operations (local)

```bash
cd terraform
terraform init \
  -backend-config="bucket=<the 0.1 workflow's output bucket>" \
  -backend-config="key=shared-base-layer/terraform.tfstate" \
  -backend-config="region=ca-central-1" \
  -backend-config="dynamodb_table=<the 0.1 workflow's output lock table>"
terraform plan
terraform apply
```
