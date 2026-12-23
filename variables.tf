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
  description = "Public subnets to create, one per availability zone in turn. At least two, for the load balancer."
  type = list(object({
    cidr_block = string
    name       = string
  }))
}

variable "az_count" {
  description = "How many availability zones to spread the subnets over."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2
    error_message = "The load balancer needs at least two availability zones."
  }
}

variable "instance_type" {
  description = "EC2 instance type for the web servers."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Fewest web servers to run."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Most web servers to scale out to."
  type        = number
  default     = 4
}

variable "desired_capacity" {
  description = "Web servers to start with."
  type        = number
  default     = 2
}
