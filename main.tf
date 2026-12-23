module "network" {
  source = "./modules/network"

  name     = var.name
  vpc_cidr = var.vpc_cidr
  subnets  = var.subnet_prefix
  az_count = var.az_count
}

module "web" {
  source = "./modules/web"

  name             = var.name
  vpc_id           = module.network.vpc_id
  subnet_ids       = module.network.subnet_ids
  instance_type    = var.instance_type
  min_size         = var.min_size
  max_size         = var.max_size
  desired_capacity = var.desired_capacity

  # Servers need the internet gateway in place to install packages on boot.
  depends_on = [module.network]
}
