variable "aws_region" {
  description = "AWS region where the VPCs, peering connection, and instances are deployed."
  type        = string
  default     = "ap-southeast-1"
}

variable "project" {
  description = "Project tag value applied to every resource."
  type        = string
  default     = "vpc-peering-challenge"
}

variable "env" {
  description = "Environment tag value applied to every resource."
  type        = string
  default     = "dev"
}

variable "vpc_a_cidr" {
  description = "CIDR block for VPC-A."
  type        = string
  default     = "10.0.0.0/16"
}

variable "vpc_a_subnet_cidr" {
  description = "Public subnet CIDR block for VPC-A."
  type        = string
  default     = "10.0.1.0/24"
}

variable "vpc_b_cidr" {
  description = "CIDR block for VPC-B."
  type        = string
  default     = "10.1.0.0/16"
}

variable "vpc_b_subnet_cidr" {
  description = "Public subnet CIDR block for VPC-B."
  type        = string
  default     = "10.1.1.0/24"
}

variable "instance_type" {
  description = "Free-tier-eligible x86_64 EC2 instance type."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = contains(["t3.micro", "t3.small", "t8i.micro", "t8i.small"], var.instance_type)
    error_message = "Use a free-tier-eligible x86_64 instance type for this account in ap-southeast-1 (t3.micro recommended)."
  }
}

variable "my_ip" {
  description = "Your public IPv4 address (without /32) allowed to SSH into EC2-A and EC2-B."
  type        = string

  validation {
    condition     = can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}$", var.my_ip)) && var.my_ip != "0.0.0.0"
    error_message = "my_ip must be a valid single IPv4 address (without CIDR suffix) and must not be 0.0.0.0."
  }
}

variable "ssh_public_key_path" {
  description = "Path to the local SSH public key file used for EC2 key pair."
  type        = string
  default     = "../keys/vpc-peering-key.pub"
}

variable "enable_peering_route_a_to_b" {
  description = "Controls whether the peering route from VPC-A to VPC-B is present (used to verify peering behavior)."
  type        = bool
  default     = true
}
