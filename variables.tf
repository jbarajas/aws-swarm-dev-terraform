variable "project_name" {
  description = "Name prefix for all resources"
  type        = string
  default     = "swarm-lab"
}

variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-west-2"
}

variable "aws_profile" {
  description = "AWS CLI profile to use for authentication"
  type        = string
  default     = null
}

variable "whitelist_ips" {
  description = "List of IP addresses for SSH access (CIDR format, e.g., [\"1.2.3.4/32\", \"5.6.7.8/32\"])"
  type        = list(string)

  validation {
    condition     = alltrue([for ip in var.whitelist_ips : can(cidrhost(ip, 0))])
    error_message = "All whitelist_ips must be valid CIDR blocks (e.g., 1.2.3.4/32)"
  }
}

variable "instance_count" {
  description = "Number of Ubuntu instances to create"
  type        = number
  default     = 4
}

variable "instance_type" {
  description = "EC2 instance type (t3a.small = 2GB RAM)"
  type        = string
  default     = "t3a.small"
}

variable "root_volume_size" {
  description = "Root volume size in GB"
  type        = number
  default     = 20
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

