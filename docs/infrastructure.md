# Infrastructure

This project uses **Terraform** for infrastructure as code, per `PROJECT_PROFILE.md`.

## Why Terraform

`PROJECT_PROFILE.md` names Terraform explicitly as the infrastructure management
tool, so no tool selection was needed. The deployment target is a Docker
container; no specific cloud provider was named in the profile, so the
Terraform config is scaffolded with no `provider` block wired up yet — that's
a decision for whoever picks the actual hosting platform (see `infra/main.tf`
for notes on likely next resources: a container registry + container host).

## Layout

```
infra/
├── main.tf        # terraform block + (empty) provider/resources
├── variables.tf    # environment variable, room for more (e.g. region)
├── outputs.tf      # empty — populated as resources are added
└── .gitignore      # excludes .terraform/, *.tfstate*, *.tfvars, crash.log
```

This is an intentionally minimal, valid skeleton — no real resources have
been provisioned or fabricated. Nothing in this pipeline ever runs
`terraform apply` (or `plan`/`init`) against a real account.

## Commands

Run these from the `infra/` directory:

- Initialize: `terraform init`
- Plan (dry run): `terraform plan`
- Apply (create/update real infrastructure): `terraform apply`
- Destroy: `terraform destroy`

## Execution model: developers apply locally

Per `PROJECT_PROFILE.md`, the infrastructure execution model is **developers
apply locally** — engineers run `terraform plan` / `terraform apply` from
their own machines, not from CI.

Consequences for tooling built on top of this:

- **CI/CD (`cicd-setup`, Phase 2) should only run `terraform plan`** (or
  `terraform validate`/`fmt -check`) as a read-only check on pull requests.
  It must **not** add a `terraform apply` stage — that would contradict this
  workflow and could apply infrastructure changes outside of a developer's
  direct control/review.
- Developers are responsible for running `terraform apply` locally after
  reviewing the plan output, typically after a PR with infra changes is
  approved.

## State backend

State is kept **local** (the default `terraform.tfstate` file in `infra/`,
already excluded by `.gitignore`) for this bootcamp/capstone-scale monolith.
This matches the "developers apply locally" model — no remote backend
(S3+DynamoDB, Terraform Cloud, etc.) has been configured, and no `backend.tf`
was scaffolded.

If the project later needs multiple people applying against shared state, or
moves to a "strictly remote" execution model, revisit this and add a remote
backend (e.g. S3 bucket + DynamoDB lock table, or Terraform Cloud) — the
skill's `templates/terraform/backend.tf` has a commented skeleton to start
from.

**Local state is a single point of failure/loss** — back up
`infra/terraform.tfstate` (e.g. via your own encrypted backup) if it starts
holding real resources, since it is gitignored and not otherwise durable.

## Provider credentials / environment variables

None are configured yet, since no cloud provider has been chosen or wired up
(see `infra/main.tf`). When a hosting target is picked, whichever Terraform
provider is added will need its own credentials, for example (illustrative
only — not yet required or configured):

- AWS: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_REGION` (or an
  assumed role / SSO profile)
- GCP: `GOOGLE_APPLICATION_CREDENTIALS` (or Application Default Credentials)
- Azure: `ARM_CLIENT_ID`, `ARM_CLIENT_SECRET`, `ARM_SUBSCRIPTION_ID`,
  `ARM_TENANT_ID`

No credentials, account IDs, or resource names have been invented or
hardcoded anywhere in `infra/`.
