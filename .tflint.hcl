# Terraform's own rules only; the AWS ruleset plugin needs a GitHub token to
# download in CI, which isn't worth it for a config this size.
plugin "terraform" {
  enabled = true
  preset  = "all"
}

# Module documentation rules are for published modules, not this repo.
rule "terraform_standard_module_structure" {
  enabled = false
}
