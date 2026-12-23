variable "name" {
  description = "Prefix for resource names. The first 6 characters name the load balancer."
  type        = string
}

variable "vpc_id" {
  description = "VPC to deploy into."
  type        = string
}

variable "subnet_ids" {
  description = "Public subnets for the load balancer and servers, in at least two availability zones."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "An Application Load Balancer needs subnets in at least two availability zones."
  }
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
}

variable "min_size" {
  description = "Fewest servers to run."
  type        = number
}

variable "max_size" {
  description = "Most servers to scale out to."
  type        = number
}

variable "desired_capacity" {
  description = "Servers to start with."
  type        = number

  validation {
    condition     = var.desired_capacity >= var.min_size && var.desired_capacity <= var.max_size
    error_message = "desired_capacity must be between min_size and max_size."
  }
}

variable "cpu_target" {
  description = "Average CPU percentage the group scales to hold."
  type        = number
  default     = 50
}
