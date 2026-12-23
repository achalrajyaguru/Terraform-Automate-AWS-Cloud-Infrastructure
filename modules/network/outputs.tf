output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.this.id
}

output "subnet_ids" {
  description = "Public subnet IDs, in the order they were given."
  value       = [for s in var.subnets : aws_subnet.public[s.name].id]
}

output "availability_zones" {
  description = "Availability zones the subnets ended up in."
  value       = distinct([for s in aws_subnet.public : s.availability_zone])
}
