variable "name" {
  description = "Prefix for resource names."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block, e.g. 10.0.0.0/16."
  }
}

variable "subnets" {
  description = "Public subnets to create. Each one lands in the next availability zone."
  type = list(object({
    name       = string
    cidr_block = string
  }))

  validation {
    condition     = length(var.subnets) >= 1
    error_message = "Give at least one subnet."
  }
}

variable "az_count" {
  description = "How many availability zones to spread the subnets over."
  type        = number
  default     = 2
}
