# Credentials come from the usual AWS places (aws configure / AWS_PROFILE /
# environment variables), never from this file.
provider "aws" {
  region = var.region

  # Tag everything this config creates so it's easy to find (and clean up)
  # in the console and on the bill.
  default_tags {
    tags = {
      Project     = var.name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
