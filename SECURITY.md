# Security

This repository is a private demo kit, shown to customers on screen.

- Nothing secret is committed: Azure access uses OpenID Connect and managed identities; the module-reader GitHub App's
  private key goes straight from its file to a GitHub secret (`scripts/demo-repos.sh publish`) and is never stored here.
- Tenant-specific values (tags, IDs) live in the azd environment and in the demo repositories' GitHub variables.
- Deploy it in a subscription meant for demonstrations, and delete it afterwards (`azd down --purge`).
- Report a problem to the repository owner directly.
