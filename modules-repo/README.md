# Contoso Terraform modules

The company's Terraform modules for Azure, built on [Azure Verified Modules](https://azure.github.io/Azure-Verified-Modules/) (AVM). Each module applies the company's rules once (names, tags, regions, private network, central logs, Entra ID-only access) so that projects state what they need, not how.

| Module | What a project gets | Built on |
|---|---|---|
| [`app-landing`](modules/app-landing) | A workload's managed identity, with a private storage account and a private key vault it can read | `storage`, `key-vault`, AVM managed identity |
| [`storage`](modules/storage) | A storage account with a private blob endpoint and central logs | AVM storage account |
| [`key-vault`](modules/key-vault) | A key vault with a private endpoint, RBAC only, central logs | AVM Key Vault |
| [`conventions`](modules/conventions) | Names, tags, regions and platform settings (no resources) | — |

## Use a module

```hcl
module "landing" {
  source = "git::https://github.com/<owner>/contoso-terraform-modules.git//modules/app-landing?ref=v1.0.0"

  app_name          = "billing"
  environment       = "prd"
  resource_group_id = var.resource_group_id
}
```

- **Pin a tag** (`?ref=vX.Y.Z`); read [CHANGELOG.md](CHANGELOG.md) before moving to a newer one.
- **This repository is private:** `terraform init` needs read access to it. In GitHub Actions, use a GitHub App token with *Contents: read* on this repository (the workflow's own token reads only its repository).
- **Providers:** `azapi` and `azurerm` (`>= 4.81`), configured by the calling project.

## Change a module

1. A branch and a pull request: `module-ci` checks format, lint, validation and the offline tests of every module.
2. Merge, add a line to [CHANGELOG.md](CHANGELOG.md), then tag: `git tag vX.Y.Z && git push origin vX.Y.Z`. The tag publishes a GitHub release; a ruleset keeps tags from being moved or deleted.
3. An AVM version is upgraded the same way: a pull request changing `version`, its tests, a release.
