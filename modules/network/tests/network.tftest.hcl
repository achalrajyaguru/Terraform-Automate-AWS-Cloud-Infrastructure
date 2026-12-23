# Runs against a mocked AWS provider: no credentials, nothing created.
#   terraform -chdir=modules/network test

mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }
}

variables {
  name     = "test"
  vpc_cidr = "10.0.0.0/16"
  subnets = [
    { name = "a", cidr_block = "10.0.1.0/24" },
    { name = "b", cidr_block = "10.0.2.0/24" },
    { name = "c", cidr_block = "10.0.3.0/24" },
  ]
}

run "subnets_spread_over_azs" {
  command = apply

  # Default az_count is 2, so the third subnet wraps back to the first AZ.
  assert {
    condition     = aws_subnet.public["a"].availability_zone == "us-east-1a"
    error_message = "First subnet should be in the first AZ."
  }
  assert {
    condition     = aws_subnet.public["b"].availability_zone == "us-east-1b"
    error_message = "Second subnet should be in the second AZ."
  }
  assert {
    condition     = aws_subnet.public["c"].availability_zone == "us-east-1a"
    error_message = "Third subnet should wrap round to the first AZ."
  }
  assert {
    condition     = length(output.availability_zones) == 2
    error_message = "Subnets should cover exactly az_count zones."
  }
}

run "outputs_keep_input_order" {
  command = apply

  assert {
    condition     = output.subnet_ids == [aws_subnet.public["a"].id, aws_subnet.public["b"].id, aws_subnet.public["c"].id]
    error_message = "subnet_ids should follow the order of var.subnets."
  }
}

run "public_route_goes_to_the_internet_gateway" {
  command = apply

  assert {
    condition     = one(aws_route_table.public.route).cidr_block == "0.0.0.0/0"
    error_message = "The public route table needs a default route."
  }
  assert {
    condition     = one(aws_route_table.public.route).gateway_id == aws_internet_gateway.this.id
    error_message = "The default route should point at the internet gateway."
  }
  assert {
    condition     = length(aws_route_table_association.public) == 3
    error_message = "Every subnet should be associated with the public route table."
  }
}

run "subnets_do_not_hand_out_public_ips" {
  command = plan

  # Public IPs are requested per instance in the launch template instead.
  assert {
    condition     = alltrue([for s in aws_subnet.public : !s.map_public_ip_on_launch])
    error_message = "Subnets shouldn't auto-assign public IPs."
  }
}

run "rejects_a_bad_cidr" {
  command = plan

  variables {
    vpc_cidr = "10.0.0.0/33"
  }

  expect_failures = [var.vpc_cidr]
}
