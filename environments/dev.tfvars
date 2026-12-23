# Small and cheap: one server that can grow to two.
#   terraform workspace select -or-create dev
#   terraform apply -var-file=environments/dev.tfvars

name        = "web-dev"
environment = "dev"
vpc_cidr    = "10.0.0.0/16"

subnet_prefix = [
  { name = "public-a", cidr_block = "10.0.1.0/24" },
  { name = "public-b", cidr_block = "10.0.2.0/24" },
]

instance_type    = "t3.micro"
min_size         = 1
max_size         = 2
desired_capacity = 1
