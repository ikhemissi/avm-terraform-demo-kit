# The billing application's Azure resources: one call to the company's landing module. The platform team's rules
# (names, tags, regions, private network, central logs, Entra ID-only access) come with it.

module "landing" {
  source = "git::https://github.com/__GITHUB_OWNER__/contoso-terraform-modules.git//modules/app-landing?ref=v1.0.0"

  app_name          = "billing"
  environment       = "prd"
  resource_group_id = var.resource_group_id
  extra_tags        = var.extra_tags
}
