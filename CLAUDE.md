# CLAUDE.md — platform-infrastructure

## What this repo is

The shared AWS base layer for HealthDots-built services: one VPC, one Aurora
PostgreSQL cluster, one S3 bucket, one KMS key, and the account's single
GitHub Actions OIDC provider. Applied once per account/environment, by a
human, never by a service's own CI. See `README.md` for the full rationale
and `docs/adr/0001-shared-base-layer.md` for how this got decided.

## Source of truth

The `terraform/` tree here is **generated**, not hand-written — by
[`healthdots-jzhu/terraform-builder`](https://github.com/healthdots-jzhu/terraform-builder)'s
`deployment_topology: shared_base_layer`. `terraform-builder.yaml` (this
repo's root) is the config that produced it. If you need to change what this
layer creates:

1. Change it in `terraform-builder` (its templates/models), not by hand-editing
   the `.tf` files here — otherwise the next regeneration silently reverts
   your fix. terraform-builder's own `CLAUDE.md` has the "Deployment
   Topologies" section and "Agent Guardrails" for working in that repo.
2. Regenerate: `terraform-builder generate -c terraform-builder.yaml`.
3. Commit the diff here.

A hand-edit to a `.tf` file here is appropriate only for something specific
to *this* account/environment that doesn't belong in the generator (e.g. a
one-off tag), not for a change that every future shared layer should also get.

## Who reads this repo's outputs

Every service generated from
`healthdots-jzhu/group-member-enrollment`'s `backstage-templates/dotnet-service`
template points its own Terraform at this repo's state via `terraform_remote_state` and reads `vpc_id`,
`aurora_cluster_endpoint`, `kms_key_arn`, `oidc_provider_arn`,
`aurora_security_group_id`, `shared_bucket_name` (see README's Outputs
table). **This layer must be applied before any service's Terraform will
plan successfully** — a service's `data.terraform_remote_state.shared` lookup
fails fast, with a clear error, if this repo's state doesn't exist yet at the
configured bucket/key. No such service exists yet: the three services in
`group-member-enrollment` (`customer-sponsor-service`, `policy-rating-service`,
`enrollment-service`) predate the template and have no Terraform of their own.

All environments a service deploys (`staging`/`beta`/`prod` in the template's
config) read this one shared layer, and a service's `service_db_name` is the
same in every environment — so as things stand, every environment of a
service would share one Aurora database and one app role. Settle per-environment
isolation (separate shared layers, or per-environment database names) before
deploying a service to more than one environment.

## Conventions carried over from the service repos

Same repo-wide conventions as `group-member-enrollment` apply here where
relevant: ADRs in `docs/adr/NNNN-title.md` for any decision that took more
than one exchange to settle; ca-central-1 as the region; ECS/Fargate for
compute (not used directly in this repo, but the shared VPC is sized with it
in mind).

## Known gaps (see README for detail)

- No Terraform-driven `CREATE DATABASE`/`CREATE ROLE` against the shared
  Aurora cluster yet — GitHub-hosted runners have no path into the private
  subnets. Each service's application-level migration step does this today.
- Single environment only — no per-environment folder split yet.

## Agent guardrails

- This is infrastructure with real blast radius (`prevent_destroy` is set on
  the Aurora cluster, the OIDC provider, and the shared bucket in the
  generated Terraform). Don't run `terraform destroy` or
  `terraform apply` from an agent session against a real AWS account; this
  repo is for generating and reviewing the Terraform, not applying it.
  Applying is workflow `1`, gated through GitHub Actions/human review.
  `terraform plan`/`terraform-config-inspect`/`terraform validate` are fine.
- Keep changes scoped to this repo's own config and docs; a shape change
  belongs in `terraform-builder` (see "Source of truth" above).
