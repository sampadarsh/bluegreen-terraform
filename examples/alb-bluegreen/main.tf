terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0, < 6.0"
    }
  }
}

provider "aws" {
  region = var.region
}

variable "region" {
  description = "AWS region for the example stack."
  type        = string
  default     = "eu-north-1"
}

variable "vpc_id" {
  description = "Existing VPC containing the ALB and the service targets."
  type        = string
}

variable "listener_arn" {
  description = "Existing ALB listener ARN that the rollout rule attaches to."
  type        = string
}

variable "name_prefix" {
  description = "Target group name prefix for this example."
  type        = string
  default     = "example-app"
}

variable "blue_weight" {
  description = "Traffic percentage sent to the blue slot."
  type        = number
  default     = 100
}

variable "green_weight" {
  description = "Traffic percentage sent to the green slot."
  type        = number
  default     = 0
}

module "rollout" {
  source = "../../"

  name_prefix  = var.name_prefix
  vpc_id       = var.vpc_id
  listener_arn = var.listener_arn
  target_port  = 8080

  path_patterns = ["/api/*"]

  blue_weight  = var.blue_weight
  green_weight = var.green_weight

  health_check_path = "/healthz"

  tags = {
    Example = "alb-bluegreen"
  }
}

output "blue_target_group_arn" {
  description = "Register blue deployment targets in this target group."
  value       = module.rollout.target_group_arns["blue"]
}

output "green_target_group_arn" {
  description = "Register green deployment targets in this target group."
  value       = module.rollout.target_group_arns["green"]
}

output "rollout_rule_arn" {
  description = "ARN of the weighted listener rule."
  value       = module.rollout.rollout_rule_arn
}

output "active_slot" {
  description = "Slot receiving all traffic, or split during a cutover."
  value       = module.rollout.active_slot
}
