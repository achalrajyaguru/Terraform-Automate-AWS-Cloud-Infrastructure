variable "subnet_prefix" {
  description = "Subnets to create: a CIDR block and a name for each."
  type = list(object({
    cidr_block = string
    name       = string
  }))
}
