# Azure Verified Modules with Terraform: from AVM to company modules in private repositories

**Build company Terraform modules on Azure Verified Modules, publish them from a private GitHub repository with tested, tagged releases, and let projects upgrade with one line; deployed with azd and Terraform.**

> **Private demo kit.** Fictional company (Contoso), fictional application (billing). Status: deployed and rehearsed on
> 2026-11-26 (acts 1 to 5, reset); see [verification](docs/verification.md).

## Why

Every project that writes its Azure resources resource by resource decides, again, how to name them, which network
they join, where their logs go and who may read them; and keeps that code up to date alone. Azure Verified Modules
(AVM) move the Azure plumbing into modules maintained by Microsoft. A platform team can then turn its own rules into a
few company modules built on AVM, so that projects state *what* they need, and upgrade with one line. When those
modules live in private repositories, consuming them needs a few deliberate choices: access, versions and releases.

## What it shows

- **Before and after:** the same private storage account with AzureRM resources and with the AVM module ([before-after/](before-after)).
- **Company modules in the AVM spirit:** conventions (names, tags, regions, platform), wrappers for storage and Key
  Vault, and `app-landing`, a workload's identity with its storage and key vault in one call ([modules-repo/](modules-repo)).
- **Rules enforced at plan time:** a non-compliant value fails in seconds, before Azure Policy.
- **Private module consumption:** a GitHub App token, read-only and valid for an hour, lets `terraform init` clone the
  private module repository; without it, the run fails ([options](docs/private-modules.md)).
- **Releases:** pull request checks (format, lint, validate, offline tests), a tag publishes a release; tags stay immutable (a tag ruleset where the GitHub plan allows it).
- **Upgrades:** a project changes `?ref=v1.0.0` to `v1.1.0`; the plan shows only what the new version adds.

## How it works

```mermaid
flowchart LR
    dev(["Platform team"]) -->|"pull request, tag"| modules["contoso-terraform-modules<br/>(private)"]
    appdev(["Application team"]) -->|"pull request"| app["contoso-app-billing<br/>(private)"]
    app -->|"workflow on a private runner"| runner["Single-use runner<br/>(Container Apps job)"]
    runner -->|"GitHub App token, Contents: read"| modules
    runner -->|"OIDC, no secret"| identity["App deployer identity"]
    identity -->|"Contributor + narrow roles"| appRg["rg-avmdemo-app<br/>identity, storage, key vault,<br/>private endpoints, locks"]
    appRg -->|"private endpoints, logs"| platform["rg-avmdemo (platform)<br/>network, private DNS,<br/>Log Analytics, state"]
```

| Who | Owns | Where |
|---|---|---|
| Platform team | Network, private DNS zones, central logs, the application's resource group, state and deployer identity | `infra/` (azd + Terraform), resource group `rg-avmdemo` |
| Platform team | Company modules, their tests and releases | `modules-repo/` → `contoso-terraform-modules` |
| Application team | One call to `app-landing`, pinned to a tag | `app-repo/` → `contoso-app-billing`, resource group `rg-avmdemo-app` |

## What runs where

| Folder | What it holds |
|---|---|
| `before-after/` | Act 1: AzureRM and AVM side by side (shown, not deployed) |
| `modules-repo/` | The content of the private module repository: modules, tests, CI, changelog, the v1.1.0 demo change |
| `app-repo/` | The content of the private application repository: Terraform and its workflow |
| `infra/` | The platform: one Terraform root deployed with azd, its modules and hooks |
| `scripts/demo-repos.sh` | Creates, publishes, plans and resets the two demo repositories |
| `docs/` | Decisions, verification, demo runbook, private module options |

## Quick start

Prerequisites: an Azure subscription with Owner rights; `az`, `azd`, Terraform ≥ 1.11, `gh` (signed in), `git`,
`python3`; private single-use runners (label `aca-agent`) serving the two demo repositories; a GitHub App with
*Contents: read*, installed on `contoso-terraform-modules` only ([runbook](docs/DEMO-RUNBOOK.md)).

```bash
az login && azd auth login
azd env new avmdemo --location francecentral
azd env set RESOURCE_TAGS "key=value,key=value"   # tags your tenant's policies require, if any
scripts/demo-repos.sh create                      # the two private repositories; their OIDC subject to azd
azd hooks run preprovision                        # remote state backend: once before the first preview
azd provision --preview                           # read the plan
azd provision
MODULES_APP_CLIENT_ID=<client id> MODULES_APP_PRIVATE_KEY_FILE=<key.pem> scripts/demo-repos.sh publish
```

`publish` writes the platform's names into the modules, tags v1.0.0, protects tags, sets the application repository's
variables and secret, and pushes it: its workflow plans and applies.

## Daily use

| Task | Command |
|---|---|
| Plan the application from this machine (act 2) | `scripts/demo-repos.sh plan` |
| Back to the start of the demo | `scripts/demo-repos.sh reset` |
| Check the modules offline | `terraform init -backend=false && terraform test` in `modules-repo/modules/<module>` |

## Design notes

- **Telemetry off, once, in the wrappers:** it would need subscription-wide deployment rights for every deployer (D3).
- **Git and tags, not a registry:** works with Terraform and GitHub alone; ranges like `~> 1.2` need a registry (D4, [options](docs/private-modules.md)).
- **Least privilege for the deployer:** its role-assignment rights are limited to the two roles the modules grant (D9).
- **Validation where the project calls:** errors name the input the project wrote (D7).

All decisions: [docs/DECISIONS.md](docs/DECISIONS.md).

## Tech stack

| Technology | Role | Version |
|---|---|---|
| Terraform | Infrastructure as code | 1.15.8 (≥ 1.11) |
| AVM storage account | `storage` module | 0.11.0 (2026-11-04) |
| AVM Key Vault | `key-vault` module | 0.13.2 (2026-11-23) |
| AVM user-assigned identity | `app-landing` module | 0.6.0 (2026-10-27) |
| AzAPI / AzureRM providers | Used by AVM and the platform | ~> 2.12 / ~> 4.81 |
| azd | Deploys the platform | — |
| GitHub Actions | Module CI and releases, application plan and apply | `create-github-app-token` 3.4.0, `setup-terraform` 4.0.1, `setup-tflint` 6.3.2 |

## Documentation

| Document | Content |
|---|---|
| [Demo runbook](docs/DEMO-RUNBOOK.md) | Preparation, the 30-minute script, fallbacks |
| [Private modules](docs/private-modules.md) | Distribution and access options, with sources |
| [Decisions](docs/DECISIONS.md) | Each design choice and why |
| [Verification](docs/verification.md) | What was checked, how and when |
| [AGENTS.md](AGENTS.md) | How the kit is built, for people and coding agents |

## Versions and preview notes

- AVM modules are versioned 0.x; the company modules pin exact versions and upgrade them through a pull request and a release.
- Tag rulesets on private repositories need GitHub Pro or above for a personal account (2026-11-26, [verification](docs/verification.md), V10); `publish` skips them with a warning.

## Clean up

`azd down --purge` removes the application's resource group (locks first), then the platform's. The two demo
repositories stay; delete them with `gh repo delete <owner>/contoso-terraform-modules` and `<owner>/contoso-app-billing`.

## Cost

To be measured after the first deployment ([verification](docs/verification.md), V13). The platform has no compute;
the application has a storage account, a key vault and two private endpoints.
