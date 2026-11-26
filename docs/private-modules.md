# Private Terraform modules: how to distribute and consume them

Checked on 2026-11-25 against the sources linked. Terraform 1.15, OpenTofu 1.10+, GitHub.com.

## Where a module can come from

| Source | Version ranges (`version = "~> 1.2"`) | Authentication from CI | Notes |
|---|---|---|---|
| **Git repository + tags** (`git::https://…//modules/x?ref=v1.2.0`) — used in this demo | No: one exact ref (tag, branch or commit) | Git credentials: a GitHub App token, a personal access token or an SSH key | Terraform and OpenTofu. [Module sources](https://developer.hashicorp.com/terraform/language/block/module) |
| Private registry (HCP Terraform, Terraform Enterprise) | Yes | Registry token | [Module sources](https://developer.hashicorp.com/terraform/language/block/module) |
| Other products implementing the registry protocol | Yes | Registry token | Expected from the protocol; not checked here |
| HTTP archive, S3, GCS | No | The store's credentials | Terraform has no Azure Blob source; an HTTPS URL to an archive works |
| OCI registry (e.g. GitHub Packages' container registry, Azure Container Registry) | Through tags | Docker credentials | **OpenTofu ≥ 1.10 only**: [release notes](https://github.com/opentofu/opentofu/releases/tag/v1.10.0), [module sources](https://opentofu.org/docs/language/modules/sources/) |

GitHub Packages offers npm, RubyGems, Maven, Gradle, NuGet and container (OCI) registries; it has no Terraform module
registry ([GitHub Packages](https://docs.github.com/en/packages/learn-github-packages/introduction-to-github-packages)).

## Reading a private Git repository from GitHub Actions

| Option | Scope | Lifetime | In this demo |
|---|---|---|---|
| The workflow's own `GITHUB_TOKEN` | Its own repository only | The job | Not enough: `terraform init` cannot clone the module repository |
| **GitHub App** with *Contents: read*, installed on the module repository only | That repository | One hour | Yes: `actions/create-github-app-token`, then git's `insteadOf` for the `init` step only |
| Fine-grained personal access token | Chosen repositories | Up to its expiry | Tied to a person |
| Deploy key (SSH) | One repository | Until removed | One key per module repository; `git::ssh://` sources |

Locally, a developer's own `gh auth token` (or SSH key) does the same: `scripts/demo-repos.sh plan`.

## Keeping projects up to date

- **Pin a tag**, read the changelog, change one `?ref=` in a pull request: the plan shows what the new version changes.
- **Dependabot** has a `terraform` ecosystem for module sources and provider constraints; private registries need a
  `registries` entry with a token in `dependabot.yml`
  ([private registries](https://docs.github.com/en/code-security/how-tos/secure-your-supply-chain/manage-your-dependency-security/configure-access-to-private-registries)).
  Whether it proposes new tags of a private Git module source is not checked here.
- **Tags are releases:** protect them (a tag ruleset refusing updates and deletions) so that a ref always means the same
  code. Commit SHAs (`?ref=<sha>`) are immutable by construction.
