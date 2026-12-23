output "server_public_ip" {
  description = "Elastic IP of the web server. Open http://<this> in a browser."
  value       = module.web.public_ip
}

output "server_private_ip" {
  description = "Private IP inside the VPC."
  value       = module.web.private_ip
}

output "server_id" {
  description = "EC2 instance ID. Shell in with: aws ssm start-session --target <this>"
  value       = module.web.instance_id
}

output "subnet_ids" {
  description = "Public subnet IDs, one per entry in subnet_prefix."
  value       = module.network.subnet_ids
}
