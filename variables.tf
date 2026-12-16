variable "name_prefix" {
  description = "Prefix for the blue/green target group names. Resulting names are <prefix>-blue and <prefix>-green, so the prefix must be at most 26 characters."
  type        = string

  validation {
    condition     = length(var.name_prefix) <= 26 && can(regex("^[a-z0-9][a-z0-9-]*$", var.name_prefix))
    error_message = "name_prefix must be lowercase alphanumeric or hyphens, start with an alphanumeric character, and be at most 26 characters."
  }
}

variable "vpc_id" {
  description = "VPC where both target groups are created."
  type        = string
}

variable "listener_arn" {
  description = "ARN of the ALB listener that owns the weighted rollout rule."
  type        = string
}

variable "rule_priority" {
  description = "Priority of the weighted listener rule. Must be unique on the listener."
  type        = number
  default     = 100
}

variable "path_patterns" {
  description = "Path patterns matched by the rollout rule."
  type        = list(string)
  default     = ["/*"]
}

variable "target_port" {
  description = "Port the service listens on in both slots."
  type        = number
  default     = 8080
}

variable "target_protocol" {
  description = "Protocol used for target group traffic and health checks."
  type        = string
  default     = "HTTP"

  validation {
    condition     = contains(["HTTP", "HTTPS"], var.target_protocol)
    error_message = "target_protocol must be HTTP or HTTPS."
  }
}

variable "target_type" {
  description = "Target type for both slots: instance or ip."
  type        = string
  default     = "ip"

  validation {
    condition     = contains(["instance", "ip"], var.target_type)
    error_message = "target_type must be instance or ip."
  }
}

variable "blue_weight" {
  description = "Percentage of matching traffic routed to the blue slot (0-100)."
  type        = number
  default     = 100

  validation {
    condition     = var.blue_weight >= 0 && var.blue_weight <= 100
    error_message = "blue_weight must be between 0 and 100."
  }
}

variable "green_weight" {
  description = "Percentage of matching traffic routed to the green slot (0-100)."
  type        = number
  default     = 0

  validation {
    condition     = var.green_weight >= 0 && var.green_weight <= 100
    error_message = "green_weight must be between 0 and 100."
  }
}

variable "health_check_path" {
  description = "HTTP path used for target group health checks."
  type        = string
  default     = "/healthz"
}

variable "health_check_matcher" {
  description = "HTTP status codes treated as healthy by the target group health check."
  type        = string
  default     = "200"
}

variable "health_check_interval" {
  description = "Seconds between health checks."
  type        = number
  default     = 15
}

variable "health_check_timeout" {
  description = "Seconds before a health check attempt is considered failed."
  type        = number
  default     = 5
}

variable "healthy_threshold" {
  description = "Consecutive successful health checks required before a target is healthy."
  type        = number
  default     = 3
}

variable "unhealthy_threshold" {
  description = "Consecutive failed health checks required before a target is unhealthy."
  type        = number
  default     = 3
}

variable "deregistration_delay" {
  description = "Seconds the load balancer waits for in-flight requests while draining a target."
  type        = number
  default     = 30

  validation {
    condition     = var.deregistration_delay >= 0 && var.deregistration_delay <= 3600
    error_message = "deregistration_delay must be between 0 and 3600 seconds."
  }
}

variable "stickiness_enabled" {
  description = "Bind sessions to one target group during a weighted split. Disable when slots must drain predictably."
  type        = bool
  default     = false
}

variable "stickiness_duration" {
  description = "Stickiness cookie duration in seconds when stickiness is enabled (1-604800)."
  type        = number
  default     = 3600

  validation {
    condition     = var.stickiness_duration >= 1 && var.stickiness_duration <= 604800
    error_message = "stickiness_duration must be between 1 and 604800 seconds."
  }
}

variable "tags" {
  description = "Additional tags applied to the target groups and listener rule."
  type        = map(string)
  default     = {}
}
