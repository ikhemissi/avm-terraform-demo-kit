# Billing application: Azure resources

The billing application's identity, storage and key vault, from the company's [`app-landing` module](https://github.com/__GITHUB_OWNER__/contoso-terraform-modules/tree/main/modules/app-landing), pinned to a release tag in [main.tf](main.tf).

- **Pull request:** the workflow plans; read the plan in the run before merging.
- **Merge to main** (or run the workflow on main by hand): the workflow applies the plan.
- **Upgrade the company modules:** change `?ref=vX.Y.Z` in [main.tf](main.tf), read the module repository's changelog, open a pull request.

The workflow signs in to Azure with OpenID Connect (no secret) and reads the private module repository with a short-lived GitHub App token (*Contents: read* on that repository only).
