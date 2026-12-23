variable "region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for every resource."
  type        = string
  default     = "web"
}

variable "environment" {
  description = "Environment label used in tags (dev, prod, ...)."
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_prefix" {
  description = "Subnets to create: a CIDR block and a name for each."
  type = list(object({
    cidr_block = string
    name       = string
  }))
}

variable "instance_type" {
  description = "EC2 instance type for the web server."
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Existing EC2 key pair for SSH. Leave null to launch without one."
  type        = string
  default     = null
}
