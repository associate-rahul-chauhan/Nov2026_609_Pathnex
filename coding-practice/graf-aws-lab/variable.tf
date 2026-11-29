# AWS region where all resources are created.
variable "aws_region" {
  description = "Aws region"
  type = string
  default =  "ap-southeast-2"
}

# Text put in front of every resource name/tag, to keep lab resources easy to find.
variable "name_prefix" {
    description = "Prefix applier to Aws Resources name/tag"
    type = string
    default = "prom-graf-lab"
}

# IP range of the whole VPC (private network). 10.42.0.0/16 = 65,536 addresses (10.42.0.0 - 10.42.255.255). CIDR - classless internet domain
variable "vpc_cidr" {
    description = "VPC CIDR block"
    type = string
    default = "10.42.0.0/16"

}

# IP range of the public subnet (has internet access, holds the monitor host). 10.42.1.0/24 = 256 addresses (10.42.1.0 - 10.42.1.255).
variable "public_subnet_cidr" {
    description = "CIDR block for public subet (monitor host)"
    type = string
    default = "10.42.1.0/24"
}
# IP range of the private subnet (no direct internet access, holds the target VM).
# NOTE: "/246" is invalid (max is /32); should be "10.42.2.0/24".
variable "private_subnet_cidr" {
    description = "CIDR block for private subet (monitor host)"
    type = string
    default = "10.42.2.0/24"
}
# Size of the EC2 server that runs Prometheus + Grafana.
variable "monitor_instance_type" {
    description = "Ec2 Instance type for the monitor VM"
    type = string
    default = "t3.small"
}

# Size of the EC2 server that gets monitored.
variable "target_instance_type" {
    description = "Ec2 Instance type for the target VM"
    type = string
    default = "t3.micro"
}


# Name of an EXISTING EC2 key pair used for SSH login.
# NOTE: default "t3.micro" is an instance type, not a key name; set your real key pair name.
variable "key_name" {
    description = "Existing Ec2 key pair name for SSH"
    type = string
    default = "pathnex_ec2_security_key"
}
# Which source IPs may open Grafana (port 3000). "0.0.0.0/0" = the whole internet; use your-IP/32 instead.
variable "grafana_ingress_cidr" {
  description = "CIDR allowed to access Grafana on port 3000 (set to your IP/32 for safety)"
  type        = string
#   default     = "106.200.3.81/32"
  default     = "0.0.0.0/0"

  # Rejects the value if it is not a valid CIDR (cidrhost errors on bad input, can() turns that into false).
  validation {
    condition     = can(cidrhost(var.grafana_ingress_cidr, 0))
    error_message = "grafana_ingress_cidr must be a valid CIDR, e.g. 203.0.113.10/32."
  }
}

# Which source IPs may SSH into the monitor host. If null, the code should fall back to grafana_ingress_cidr.
variable "ssh_ingress_cidr" {
  description = "CIDR allowed to SSH into the monitor host. Defaults to grafana_ingress_cidr when null."
  type        = string
  default     = null
  # Allows the value to be null (not set).
  nullable    = true

  # If null it passes; otherwise it must be a valid CIDR.
  validation {
    condition     = var.ssh_ingress_cidr == null ? true : can(cidrhost(var.ssh_ingress_cidr, 0))
    error_message = "ssh_ingress_cidr must be null or a valid CIDR."
  }
}

# Login username for Grafana.
variable "grafana_admin_user" {
  description = "Grafana admin username"
  type        = string
  default     = "root"
}

# Login password for Grafana.
# NOTE: a real password as default is committed to git; pass it via TF_VAR_grafana_admin_password instead.
variable "grafana_admin_password" {
  description = "Grafana admin password"
  type        = string
  default     = "Root@2026!"
  # Hides the value in terraform plan/apply output (it is still stored in the state file).
  sensitive   = true
}
