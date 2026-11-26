#!/usr/bin/env bash
# Deletes the application's resource group before the platform's: its resources (deployed by the application
# repository, not by azd) use the platform's subnet and DNS zones. Removes the demo's delete locks first, and purges
# the application's soft-deleted key vaults so that the next deployment can reuse their names.
set -euo pipefail
RG="rg-${AZURE_ENV_NAME:?}-app"

if [[ "$(az group exists -n "$RG")" != "true" ]]; then
  echo "Resource group $RG does not exist"
  exit 0
fi
for lock in $(az lock list -g "$RG" --query '[].id' -o tsv); do
  echo "Deleting lock ${lock##*/}"
  az lock delete --ids "$lock" -o none
done
VAULTS="$(az keyvault list -g "$RG" --query '[].name' -o tsv)"
echo "Deleting resource group $RG (this takes several minutes)..."
az group delete -n "$RG" --yes -o none
for vault in $VAULTS; do
  echo "Purging soft-deleted Key Vault $vault..."
  az keyvault purge -n "$vault" -o none
done
