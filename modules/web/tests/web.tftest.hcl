# Runs against a mocked AWS provider: no credentials, nothing created.
#   terraform -chdir=modules/web test

mock_provider "aws" {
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

  # Some IDs and ARNs are checked by the provider, so give them a real shape.
  mock_resource "aws_launch_template" {
    defaults = {
      id             = "lt-0123456789abcdef0"
      latest_version = 1
    }
  }
  mock_resource "aws_iam_instance_profile" {
    defaults = {
      arn = "arn:aws:iam::123456789012:instance-profile/test-web"
    }
  }
  mock_resource "aws_lb_target_group" {
    defaults = {
      arn = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/test/0123456789abcdef"
    }
  }
  mock_resource "aws_lb" {
    defaults = {
      arn      = "arn:aws:elasticloadbalancing:us-east-1:123456789012:loadbalancer/app/test/0123456789abcdef"
      dns_name = "test-123.us-east-1.elb.amazonaws.com"
    }
  }
}

variables {
  name             = "test"
  vpc_id           = "vpc-0123456789abcdef0"
  subnet_ids       = ["subnet-aaaa", "subnet-bbbb"]
  instance_type    = "t3.micro"
  min_size         = 2
  max_size         = 4
  desired_capacity = 2
}

run "servers_only_take_traffic_from_the_load_balancer" {
  command = apply

  assert {
    condition     = aws_vpc_security_group_ingress_rule.web_from_alb.referenced_security_group_id == aws_security_group.alb.id
    error_message = "Instance ingress should come from the ALB security group."
  }
  assert {
    condition     = aws_vpc_security_group_ingress_rule.web_from_alb.cidr_ipv4 == null
    error_message = "Instance ingress must not be open to a CIDR range."
  }
  assert {
    condition     = aws_vpc_security_group_egress_rule.alb_to_vpc.cidr_ipv4 == "10.0.0.0/16"
    error_message = "The ALB should only forward into the VPC."
  }
}

run "instances_are_hardened" {
  command = apply

  assert {
    condition     = one(aws_launch_template.web.metadata_options).http_tokens == "required"
    error_message = "IMDSv2 should be required."
  }
  assert {
    condition     = one(aws_launch_template.web.metadata_options).http_put_response_hop_limit == 1
    error_message = "Metadata hop limit should be 1."
  }
  assert {
    condition     = one(one(aws_launch_template.web.block_device_mappings).ebs).encrypted == "true"
    error_message = "Root volume should be encrypted."
  }
  assert {
    condition     = aws_launch_template.web.image_id == "ami-0123456789abcdef0"
    error_message = "Launch template should use the looked-up Ubuntu AMI."
  }
}

run "group_spans_subnets_and_uses_elb_health" {
  command = apply

  assert {
    condition     = toset(aws_autoscaling_group.web.vpc_zone_identifier) == toset(var.subnet_ids)
    error_message = "The group should use every subnet given."
  }
  assert {
    condition     = aws_autoscaling_group.web.health_check_type == "ELB"
    error_message = "Unhealthy targets should be replaced, so use ELB health checks."
  }
  assert {
    condition     = aws_autoscaling_group.web.min_size == 2 && aws_autoscaling_group.web.max_size == 4
    error_message = "Group size should come from the variables."
  }
}

run "listener_forwards_to_the_servers" {
  command = apply

  assert {
    condition     = aws_lb_listener.http.port == 80 && one(aws_lb_listener.http.default_action).type == "forward"
    error_message = "Port 80 should forward to the target group."
  }
  assert {
    condition     = aws_lb.web.drop_invalid_header_fields
    error_message = "The ALB should drop invalid headers."
  }
  assert {
    condition     = output.url == "http://test-123.us-east-1.elb.amazonaws.com"
    error_message = "url should be the ALB's DNS name over http."
  }
}

run "startup_page_names_the_project" {
  command = plan

  assert {
    condition     = strcontains(base64decode(aws_launch_template.web.user_data), "<h1>test is up</h1>")
    error_message = "User data should render the name into the page."
  }
}

run "needs_two_subnets" {
  command = plan

  variables {
    subnet_ids = ["subnet-aaaa"]
  }

  expect_failures = [var.subnet_ids]
}

run "desired_capacity_must_fit_the_range" {
  command = plan

  variables {
    desired_capacity = 5
  }

  expect_failures = [var.desired_capacity]
}
