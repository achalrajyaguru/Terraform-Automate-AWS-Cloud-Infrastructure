# Three zones, never fewer than two servers.
#   terraform workspace select -or-create prod
#   terraform apply -var-file=environments/prod.tfvars

name        = "web-prod"
environment = "prod"
vpc_cidr    = "10.1.0.0/16"

subnet_prefix = [
  { name = "public-a", cidr_block = "10.1.1.0/24" },
  { name = "public-b", cidr_block = "10.1.2.0/24" },
  { name = "public-c", cidr_block = "10.1.3.0/24" },
]
az_count = 3

instance_type    = "t3.small"
min_size         = 2
max_size         = 6
desired_capacity = 3
