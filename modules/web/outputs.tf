output "url" {
  description = "Public URL of the load balancer."
  value       = "http://${aws_lb.web.dns_name}"
}

output "alb_dns_name" {
  description = "DNS name of the load balancer, for a CNAME or alias record."
  value       = aws_lb.web.dns_name
}

output "asg_name" {
  description = "Name of the Auto Scaling group."
  value       = aws_autoscaling_group.web.name
}
