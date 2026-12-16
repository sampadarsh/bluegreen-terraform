output "rollout_rule_arn" {
  description = "ARN of the weighted listener rule that splits traffic between slots."
  value       = aws_lb_listener_rule.rollout.arn
}

output "target_group_arns" {
  description = "Map of slot name (blue/green) to target group ARN. Register the blue deployment in blue and the green deployment in green."
  value       = { for slot, tg in aws_lb_target_group.this : slot => tg.arn }
}

output "target_group_names" {
  description = "Map of slot name (blue/green) to target group name."
  value       = { for slot, tg in aws_lb_target_group.this : slot => tg.name }
}

output "traffic_split" {
  description = "Configured weight per slot."
  value = {
    blue  = var.blue_weight
    green = var.green_weight
  }
}

output "active_slot" {
  description = "Slot receiving all traffic, or \"split\" during a cutover."
  value       = var.blue_weight == 100 ? "blue" : (var.green_weight == 100 ? "green" : "split")
}
