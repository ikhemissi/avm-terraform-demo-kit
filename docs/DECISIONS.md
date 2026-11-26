# Decisions

Choices made for this kit, and why. Newest last; a decision that changes is superseded by a new line, not rewritten.

| # | Date | Decision | Why |
|---|---|---|---|
| D1 | 2026-11-25 | A fictional company, Contoso, in every name (repositories, modules, prefix `cto`). | The kit is shown to customers; no customer's name may appear in it. |
| D2 | 2026-11-25 | The kit holds the content of two demo repositories (`modules-repo/`, `app-repo/`); `scripts/demo-repos.sh` creates and publishes them as private repositories. | The demo is about consuming *private* modules: two real repositories show the access problem and its fix. |
| D3 | 2026-11-25 | AVM telemetry off (`enable_telemetry = false`) in every company module. | With telemetry on, the deployer needs deployment rights at subscription scope, and every apply rewrites the telemetry deployment ([AVM telemetry](https://azure.github.io/Azure-Verified-Modules/help-support/telemetry/)): broader rights and noisier plans. Set once in the wrappers: the kind of decision a platform team makes for everyone. |
| D4 | 2026-11-25 | Distribution through a Git repository and tags; registries and OCI shown as options only. | Works with Terraform and with what a GitHub-only company has; GitHub Packages has no Terraform registry, and OCI module sources need OpenTofu ([options](private-modules.md)). |
| D5 | 2026-11-25 | One repository, one tag for every module (semantic versioning). | The simplest start; split per module when release cadences diverge. |
| D6 | 2026-11-25 | Wrappers keep AVM's standard interfaces (`lock`, `role_assignments`, `private_endpoints`, diagnostics) and add only company inputs (`app_name`, `environment`, `instance`). | Teams learn AVM's interfaces once; a new AVM option is a small, backward-compatible change in a wrapper (act 4). |
| D7 | 2026-11-25 | Validation in the module a project calls (`app-landing` validates its inputs too). | The error names the input the project wrote, in seconds, before Azure Policy; `terraform test` cannot expect failures from a child module. |
| D8 | 2026-11-25 | Platform settings are names (`conventions/settings.tf`); resource IDs are built from the caller's subscription. | No subscription ID in a repository or on screen. |
| D9 | 2026-11-25 | The application's workflow signs in with OpenID Connect to a managed identity with Contributor on its resource group only, plus: Role Based Access Control Administrator limited by a condition to two data roles, a custom role for locks, join rights on the platform's subnet and DNS zones. | Least privilege: the identity can do what the modules do and nothing else; Contributor cannot manage locks. |
| D10 | 2026-11-25 | The OIDC subject is read from GitHub (`actions/oidc/customization/sub`) before provisioning. | Newer repositories put immutable owner and repository IDs in the subject; a guessed subject fails the sign-in. |
| D11 | 2026-11-25 | The module-reader token is given to git only for `terraform init` (`GIT_CONFIG_*` variables of that step). | No credential left in the runner's git configuration for later steps. |
| D12 | 2026-11-26 | The demo application runs in `dev`. | Production key vaults get purge protection: a rehearsed and redeployed demo could not reuse the vault's name for 90 days. |
| D13 | 2026-11-26 | Workflows run on private, single-use runners on Azure Container Apps (`runs-on: aca-agent`). | Private repositories draw GitHub-hosted minutes; self-hosted runners don't ([billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions)). Also a point to make: private runners for private modules. |
| D14 | 2026-11-26 | No `check-avm-inputs` script. | `terraform validate` already rejects an input the pinned AVM version doesn't declare; CI runs it on every module. |
