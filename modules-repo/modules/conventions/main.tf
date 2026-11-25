# The company's conventions, in one place: names, tags and the platform settings every module reads. No resources.
# settings.tf holds the platform's values; scripts/demo-repos.sh writes them when it creates the repository.

locals {
  name_suffix = "${var.app_name}-${var.environment}-${var.instance}"

  company_tags = {
    app        = var.app_name
    env        = var.environment
    managed_by = "terraform"
    owner      = "platform-team"
  }
}
