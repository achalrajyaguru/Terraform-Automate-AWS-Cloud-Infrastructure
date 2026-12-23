output "url" {
  description = "Open this in a browser. Refresh a few times to see different servers answer."
  value       = module.web.url
}

output "asg_name" {
  description = "Auto Scaling group name, for the console or the AWS CLI."
  value       = module.web.asg_name
}

output "vpc_id" {
  description = "ID of the VPC."
  value       = module.network.vpc_id
}

output "subnet_ids" {
  description = "Public subnet IDs, one per entry in subnet_prefix."
  value       = module.network.subnet_ids
}
