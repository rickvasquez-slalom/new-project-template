# Project Profile

Filled in during the Phase 0 interview of `/bootstrap-project`. Every setup subagent reads this file as its single source of truth — none of them should guess at these answers.

- **Project name**:
- **Target directory** (absolute path — where the finished project ends up; informational only, no subagent writes here directly):
- **Staging directory** (absolute path, inside the session scratchpad — every subagent in Phases 0-4 reads/writes here; promoted to the target directory in a single copy at Phase 4.5):
- **Primary language / stack**:
- **Language/runtime version**: (specific version pinned by the user, or "latest stable/LTS — recommend")
- **Package manager**:
- **Framework** (if any):
- **Testing framework**: (chosen framework, or "recommend idiomatic default")
- **Linting/formatting**: (chosen tools, or "recommend idiomatic default")
- **CI/CD tool**: (GitHub Actions / GitLab CI / CircleCI / Jenkins / other / none)
- **CI/CD runner topology**: (hosted/managed runners / self-hosted or local runners / unsure)
- **MCP integrations needed**:
- **Deployment target**: (Docker / Kubernetes / serverless / VM / unsure)
- **Cloud provider**: (AWS / Azure / GCP / none — local/on-prem only / unsure)
- **Infrastructure management tool**: (Terraform / Pulumi / AWS CDK / Bicep / CloudFormation / none for now / unsure-recommend)
- **Infrastructure execution model**: (developers apply locally / strictly remote — only CI/CD applies / unsure-recommend)
- **Observability needs**: (logging only / logging+tracing+metrics / specific vendor / none for now)
- **Architecture expectations**: (monolith / modular monolith / microservices / unsure) + expected scale notes
- **Architecture suggestion given during interview**: (the short recommendation synthesized from stack + cloud provider + scale, presented to the user before Group 5; note whether they accepted it as-is or redirected it)
- **Debugging environment**: (standard local / remote / in-container / unsure)
- **Other constraints**: (compliance, monorepo vs standalone, existing conventions to follow)
