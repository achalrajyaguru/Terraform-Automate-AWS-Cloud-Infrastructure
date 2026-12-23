output "server_public_ip" {
  description = "Elastic IP of the web server. Open http://<this> in a browser."
  value       = aws_eip.one.public_ip
}

output "server_private_ip" {
  description = "Private IP inside the VPC."
  value       = aws_instance.web-server-instance.private_ip
}

output "server_id" {
  description = "EC2 instance ID."
  value       = aws_instance.web-server-instance.id
}
