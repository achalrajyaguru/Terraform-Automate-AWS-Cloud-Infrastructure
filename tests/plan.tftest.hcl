# Plans the whole stack against a mocked AWS provider. CI runs it once per
# environment file, which catches a tfvars change that breaks a validation
# (say, desired_capacity above max_size) before anyone runs apply.
#   terraform test -var-file=environments/prod.tfvars

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }
  mock_data "aws_vpc" {
    defaults = {
      cidr_block = "10.0.0.0/16"
    }
  }
  mock_data "aws_ami" {
    defaults = {
      id = "ami-0123456789abcdef0"
    }
  }
}

run "plan" {
  command = plan

  assert {
    condition     = length(var.subnet_prefix) >= var.az_count
    error_message = "Give at least one subnet per availability zone, or some zones go unused."
  }
  assert {
    # Mask each subnet's address with the VPC's prefix length; it should land
    # on the VPC's own network address.
    condition = alltrue([for s in var.subnet_prefix :
      cidrhost("${split("/", s.cidr_block)[0]}/${split("/", var.vpc_cidr)[1]}", 0) == cidrhost(var.vpc_cidr, 0)
    ])
    error_message = "Every subnet must sit inside vpc_cidr."
  }
}
