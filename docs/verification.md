# Verification

What was checked, how and when. The README states only what this page shows, or says "expected" and why.

| # | Check | How | Result |
|---|---|---|---|
| V0 | Mocked tests don't catch a missing required argument inside an AVM module | First real plan | 2026-11-26: the blob diagnostic setting needed a `name`; fixed in `storage` |
| V1 | The company modules' rules hold (names, tags, regions, environments, platform IDs) | `terraform test` in each `modules-repo/modules/*` (mocked providers) | 2026-11-25: 11 tests pass (Terraform 1.15.8; AVM storage 0.11.0, Key Vault 0.13.2, identity 0.6.0) |
| V2 | The AVM input names used by the wrappers exist in the pinned versions | `terraform validate` in each module | 2026-11-25: valid |
| V3 | The v1.1.0 change is backward compatible and its tests pass | `git apply demo-changes/v1.1.0-delete-lock.patch`, then `terraform test` | 2026-11-25: 11 tests pass |
| V4 | A project consumes the module through a Git source with a tag | `app-repo` with `git::file://…//modules/app-landing?ref=v1.0.0`, `terraform init` and `validate` | 2026-11-25: valid; AVM modules downloaded |
| V5 | A non-compliant value fails at plan, before Azure | `environment = "prod"` in `app-repo/main.tf`, `terraform plan` | 2026-11-25: "environment must be dev, tst or prd." in 4 s |
| V6 | "Before" and "after" describe the same storage account | `terraform validate`; AVM 0.11.0 variable defaults read (ZRS, TLS 1.2, no shared keys, no public network access, no public containers) | 2026-11-25: valid; defaults match |
| V7 | The platform deploys; the deployer's role-assignment condition is accepted | `azd provision --preview`, then `azd provision` | 2026-11-26: 27 added, 0 changed, 0 destroyed, in 5 min 52 s (azd 1.39.1, AzureRM 4.81), condition included |
| V8 | The application deploys from its workflow (OIDC, GitHub App token, private runner) | `scripts/demo-repos.sh publish`, the first run | 2026-11-26: 13 added in about 2 min 10 s (job); a real plan from the laptop (`scripts/demo-repos.sh plan`): 78 s with the first `init` |
| V9 | Without the module token, `terraform init` fails | Branch `demo/no-token`, run by hand (`gh workflow run terraform --ref demo/no-token`) | 2026-11-26: "Failed to download module … could not read Username for 'https://github.com'" |
| V10 | The tag ruleset refuses moving a tag | `git push --force origin v1.1.0` | 2026-11-26: not available: the rulesets API answers "Upgrade to GitHub Pro or make this repository public" for a private repository of a free personal account; the demo skips this moment |
| V11 | Upgrading to v1.1.0 with `lock_enabled = true` only adds locks | The pull request's plan | 2026-11-26: 3 to add (2 locks, the Key Vault module's `time_sleep`), 0 to change; applied in about 2 min; `scripts/demo-repos.sh reset` removed them (3 destroyed) |
| V14 | Module CI on a pull request, and a tag's release | `module-ci` | 2026-11-26: pull request about 2 min; tag (validation + release) about 4 min |
| V12 | `azd down` removes the application's and the platform's resources, locks included | `azd down --purge` | pending |
| V13 | The cost of an idle day, and of a day of use | Cost Management, by meter and day | pending |
