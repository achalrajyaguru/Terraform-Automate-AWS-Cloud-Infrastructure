# Resources were renamed to snake_case. These blocks let an existing state
# follow the new names instead of destroying and recreating everything.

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
