# Demo runbook

A 30-minute script, plus 5 minutes of buffer, written so that someone else can run it. Message: **standards change in one
place; projects upgrade with one line.**

## Preparation (once, at least 3 days before)

1. **Runners:** the private runners serve `contoso-terraform-modules` and `contoso-app-billing` (see the README).
2. **Module-reader GitHub App** (Settings → Developer settings → GitHub Apps → New): webhook off, Repository
   permissions → *Contents: Read-only*; install it on `contoso-terraform-modules` only; generate a private key.
3. **Deploy** (README, Quick start): `scripts/demo-repos.sh create`, `azd provision --preview`, `azd provision`, then
   `MODULES_APP_CLIENT_ID=… MODULES_APP_PRIVATE_KEY_FILE=… scripts/demo-repos.sh publish`. Keep the first green run of
   `contoso-app-billing`: it is act 3's evidence.
4. **Fallback run without access:** in `.demo/contoso-app-billing`, a branch `demo/no-token` without the
   *Get a token for the module repository* step and without the `GIT_CONFIG_*` lines; push it, then run it by hand
   (`gh workflow run terraform --repo <owner>/contoso-app-billing --ref demo/no-token`: branches other than `main` don't
   start the workflow); keep the red run's link.
5. **Screenshots** of each act's key screen, and the plan of act 5 saved as text.
6. **Rehearse** with a timer, then `scripts/demo-repos.sh reset` (wait for the application's workflow to finish).

## Before the session (15 minutes)

- [ ] `az account show` and `gh auth status` show the right accounts; `azd env select avmdemo`.
- [ ] VS Code on `before-after/`, `.demo/contoso-terraform-modules`, `.demo/contoso-app-billing`; font ≥ 18.
- [ ] Browser tabs: modules repository (pull requests, Actions, Releases), application repository (Actions),
      the portal on `rg-avmdemo-app`, the [AVM storage module on the Terraform Registry](https://registry.terraform.io/modules/Azure/avm-res-storage-storageaccount/azurerm/0.11.0).
- [ ] `modules-repo/demo-changes/v1.1.0-delete-lock.md` open; notifications off; fallback folder open.

## Steps

| Time | Act | Do | Say |
|---|---|---|---|
| 0:00 | **1. Before and after** | `before-after/azurerm/main.tf` and `before-after/avm/main.tf` side by side; `grep -cv '^\s*$' before-after/*/main.tf` (60 vs 44); the Registry page: inputs, examples, version. | "Same private storage account. On the left, every project decides and maintains each setting. On the right, the module is maintained for us; we choose options through a standard interface." |
| 0:05 | **2. Company modules** | `modules/conventions` (names, tags, regions), `modules/storage/main.tf` (AVM pinned, telemetry off, private endpoint, logs), `modules/app-landing/main.tf` (identity + storage + key vault). Then `contoso-app-billing/main.tf`: one call. **Live:** set `environment = "development"`, run `scripts/demo-repos.sh plan`: the error in seconds. Revert. | "The platform team writes the rules once, in the AVM spirit: same interfaces, company defaults. A project cannot even plan a non-compliant value." |
| 0:11 | **3. Private modules** | The `source` line (`?ref=v1.0.0`). The green run: token step, `terraform init` downloading the module. Then the red `demo/no-token` run. Then [the options](private-modules.md): registry, OCI with OpenTofu, Dependabot. | "The workflow's own token reads only its repository. A GitHub App with read-only access to the module repository gives a one-hour token; nothing secret in the Terraform code." |
| 0:17 | **4. A new version** | `demo-changes/v1.1.0-delete-lock.md`: branch, change, pull request; `module-ci` checks (format, lint, validate, tests); merge; `git tag v1.1.0 && git push origin v1.1.0`; the release job and page (the checks take about 2 min, the tag's run about 4: explain the checks meanwhile). | "A new optional input is a minor version. The pipeline proves it, the tag publishes it, nobody is forced to take it. A tag must never move: a tag ruleset enforces it (GitHub Pro or above for private repositories), or pin commit SHAs." |
| 0:25 | **5. Upgrade a project** | In `contoso-app-billing`: `?ref=v1.0.0` → `v1.1.0`, add `lock_enabled = true`, pull request; the plan adds only the locks (3 to add: 2 locks and a helper); merge (apply about 2 min); the portal's Locks blade on the storage account. | "One line to upgrade, a plan to review, and the new standard is live." |
| 0:30 | Close | Back to the slides. | "We propose to pilot this with two modules and one workload." |

## If something fails

Each act stands alone: switch to its screenshot or recorded run and keep the story.

| Symptom | Likely cause | Fix |
|---|---|---|
| Workflow queued, never starts | The private runner job doesn't serve this repository | Check the runner job (runners project); fallback: recorded run |
| `AADSTS700213` at the Azure sign-in | The federated credential's subject differs from the token's | `scripts/demo-repos.sh create` again, then `azd provision` |
| `terraform init` cannot clone the module repository | The GitHub App isn't installed on it, or the variable/secret is wrong | App installation; `MODULES_APP_CLIENT_ID`, `MODULES_APP_PRIVATE_KEY` |
| Apply fails on a role assignment | A role outside the two allowed by the deployer's condition | Only the company modules' roles can be granted (D9) |

## After the session

`scripts/demo-repos.sh reset` to show it again, or `azd down --purge` to delete everything (locks included).
