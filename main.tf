locals {
  slots = {
    blue  = var.blue_weight
    green = var.green_weight
  }
}

resource "aws_lb_target_group" "this" {
  for_each = local.slots

  name                 = "${var.name_prefix}-${each.key}"
  port                 = var.target_port
  protocol             = var.target_protocol
  vpc_id               = var.vpc_id
  target_type          = var.target_type
  deregistration_delay = var.deregistration_delay

  health_check {
    enabled             = true
    path                = var.health_check_path
    protocol            = var.target_protocol
    matcher             = var.health_check_matcher
    interval            = var.health_check_interval
    timeout             = var.health_check_timeout
    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold
  }

  tags = merge(var.tags, {
    Slot = each.key
  })
}

resource "aws_lb_listener_rule" "rollout" {
  listener_arn = var.listener_arn
  priority     = var.rule_priority

  condition {
    path_pattern {
      values = var.path_patterns
    }
  }

  action {
    type = "forward"

    forward {
      stickiness {
        enabled  = var.stickiness_enabled
        duration = var.stickiness_duration
      }

      target_group {
        arn    = aws_lb_target_group.this["blue"].arn
        weight = var.blue_weight
      }

      target_group {
        arn    = aws_lb_target_group.this["green"].arn
        weight = var.green_weight
      }
    }
  }

  tags = var.tags
}

# Surfaces a misconfigured split during plan/apply. Check blocks emit warnings
# rather than hard errors; the module's own tests gate apply on this condition.
check "traffic_split" {
  assert {
    condition     = var.blue_weight + var.green_weight == 100
    error_message = "blue_weight and green_weight must sum to 100 so matching traffic is fully accounted for."
  }
}
