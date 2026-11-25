# Changelog

Versions follow semantic versioning, for the whole repository (one tag, every module):
MAJOR for a change that breaks a caller, MINOR for a new optional input or module, PATCH for a fix.

## v1.0.0

- `conventions`: company names, tags, regions and platform settings.
- `storage`: private blob endpoint, central logs, Entra ID-only access, blob readers. AVM storage 0.11.0.
- `key-vault`: private, RBAC only, central logs, purge protection in production. AVM Key Vault 0.13.2.
- `app-landing`: a workload's identity, storage and key vault in one call. AVM managed identity 0.6.0.
