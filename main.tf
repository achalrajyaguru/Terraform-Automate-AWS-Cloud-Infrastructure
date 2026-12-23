module "network" {
  source = "./modules/network"

  name     = var.name
  vpc_cidr = var.vpc_cidr
  subnets  = var.subnet_prefix
}

module "web" {
  source = "./modules/web"

  name          = var.name
  vpc_id        = module.network.vpc_id
  subnet_id     = module.network.subnet_ids[0]
  instance_type = var.instance_type

  # The elastic IP needs the internet gateway attached first.
  depends_on = [module.network]
}
