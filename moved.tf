# Resources were renamed to snake_case, then moved into modules. These blocks
# let a state from any earlier version follow along instead of destroying and
# recreating everything. The subnet keys assume the default terraform.tfvars.

moved {
  from = aws_vpc.prod-vpc
  to   = aws_vpc.main
}

moved {
  from = aws_internet_gateway.gw
  to   = aws_internet_gateway.main
}

moved {
  from = aws_route_table.prod-route-table
  to   = aws_route_table.public
}

moved {
  from = aws_subnet.subnet-1
  to   = aws_subnet.public
}

moved {
  from = aws_route_table_association.a
  to   = aws_route_table_association.public
}

moved {
  from = aws_security_group.allow_web
  to   = aws_security_group.web
}

moved {
  from = aws_network_interface.web-server-nic
  to   = aws_network_interface.web
}

moved {
  from = aws_eip.one
  to   = aws_eip.web
}

moved {
  from = aws_instance.web-server-instance
  to   = aws_instance.web
}

moved {
  from = aws_vpc.main
  to   = module.network.aws_vpc.this
}

moved {
  from = aws_internet_gateway.main
  to   = module.network.aws_internet_gateway.this
}

moved {
  from = aws_route_table.public
  to   = module.network.aws_route_table.public
}

moved {
  from = aws_subnet.public
  to   = module.network.aws_subnet.public["prod_subnet"]
}

moved {
  from = aws_route_table_association.public
  to   = module.network.aws_route_table_association.public["prod_subnet"]
}

moved {
  from = aws_security_group.web
  to   = module.web.aws_security_group.web
}

moved {
  from = aws_network_interface.web
  to   = module.web.aws_network_interface.web
}

moved {
  from = aws_eip.web
  to   = module.web.aws_eip.web
}

moved {
  from = aws_instance.web
  to   = module.web.aws_instance.web
}

moved {
  from = aws_iam_role.web
  to   = module.web.aws_iam_role.web
}

moved {
  from = aws_iam_instance_profile.web
  to   = module.web.aws_iam_instance_profile.web
}

moved {
  from = aws_iam_role_policy_attachment.ssm
  to   = module.web.aws_iam_role_policy_attachment.ssm
}
