# bluegreen-terraform

Terraform module for blue/green rollouts of stateless services behind a weighted
ALB listener rule.

## What and why

Blue/green with a load balancer usually degrades into two target groups, a
manually edited listener weight, and a runbook nobody follows at 03:00. This
module makes the traffic split a declared input:

- Creates two target groups, `<name_prefix>-blue` and `<name_prefix>-green`, with
  identical health checks and deregistration settings.
- Attaches one path-based listener rule that forwards to both target groups with
  configurable weights (`blue_weight` / `green_weight`).
- Exposes the target group ARNs so a deploy pipeline can register the new
  deployment in the idle slot, shift weight, and drain the old slot.

The blast radius of a change is one listener rule plus the two target groups it
owns. Existing listener default actions and other rules are untouched.

## Install

Reference the module from a Terraform stack (Terraform >= 1.5, AWS provider
>= 5.0, < 6.0):

```hcl
module "checkout_rollout" {
  source = "git::https://github.com/sampadarsh/bluegreen-terraform.git?ref=main"

  name_prefix  = "checkout-api"
  vpc_id       = var.vpc_id
  listener_arn = var.alb_listener_arn
  target_port  = 8080
  path_patterns = ["/api/*"]

  blue_weight  = 100
  green_weight = 0

  health_check_path = "/healthz"

  tags = {
    Team    = "payments"
    Service = "checkout-api"
  }
}
```

## Usage: rollout and rollback

1. **Deploy green, keep it dark.** Register the new deployment's targets in
   `module.checkout_rollout.target_group_arns["green"]` and wait for them to
   report healthy in the target group.
2. **Canary.** Set `blue_weight = 95`, `green_weight = 5` and apply. Watch error
   rate and latency for the green slot.
3. **Shift traffic.** Move to `70/30`, then `0/100`. Weights must sum to 100.
4. **Drain blue.** Leave blue registered until `deregistration_delay` has passed
   and no in-flight requests remain, then deregister its targets.
5. **Rollback.** Set `blue_weight = 100`, `green_weight = 0` and apply. This only
   edits the listener rule; target groups are not replaced.

Outputs:

| Output | Description |
| --- | --- |
| `rollout_rule_arn` | ARN of the weighted listener rule. |
| `target_group_arns` | Map `blue`/`green` to target group ARN. |
| `target_group_names` | Map `blue`/`green` to target group name. |
| `traffic_split` | Configured weights per slot. |
| `active_slot` | `blue`, `green`, or `split` during a cutover. |

## Inputs

| Name | Type | Default | Description |
| --- | --- | --- | --- |
| `name_prefix` | `string` | n/a | Prefix for target group names; max 26 chars. |
| `vpc_id` | `string` | n/a | VPC for both target groups. |
| `listener_arn` | `string` | n/a | ALB listener that owns the rollout rule. |
| `rule_priority` | `number` | `100` | Priority of the weighted rule. |
| `path_patterns` | `list[string]` | `["/*"]` | Paths matched by the rule. |
| `target_port` | `number` | `8080` | Service port in both slots. |
| `target_protocol` | `string` | `"HTTP"` | `HTTP` or `HTTPS`. |
| `target_type` | `string` | `"ip"` | `ip` or `instance`. |
| `blue_weight` | `number` | `100` | Traffic percentage for blue (0-100). |
| `green_weight` | `number` | `0` | Traffic percentage for green (0-100). |
| `health_check_path` | `string` | `"/healthz"` | Health check path. |
| `health_check_matcher` | `string` | `"200"` | Healthy HTTP status codes. |
| `health_check_interval` | `number` | `15` | Seconds between health checks. |
| `health_check_timeout` | `number` | `5` | Health check timeout in seconds. |
| `healthy_threshold` | `number` | `3` | Checks required to mark healthy. |
| `unhealthy_threshold` | `number` | `3` | Failures required to mark unhealthy. |
| `deregistration_delay` | `number` | `30` | Drain wait in seconds (0-3600). |
| `stickiness_enabled` | `bool` | `false` | Bind sessions to one slot. |
| `stickiness_duration` | `number` | `3600` | Stickiness cookie lifetime in seconds. |
| `tags` | `map(string)` | `{}` | Tags applied to module resources. |

## Failure modes

- **Weights do not sum to 100.** The `check "traffic_split"` block warns during
  plan/apply but Terraform check blocks are warnings, not errors, so apply is
  not blocked. Keep the sum at 100 in the calling stack (for example with a
  `precondition` or a policy check) before applying.
- **Green unhealthy while weight is non-zero.** ALB returns 502/503 for targets
  that fail health checks; shift weight back to blue (`100/0`) first, then debug
  the green deployment.
- **Stuck sessions during drain.** With `stickiness_enabled = true`, existing
  cookies keep routing to the old slot until `stickiness_duration` expires.
  Disable stickiness for services that must drain deterministically.
- **Long-lived connections outlive the drain window.** `deregistration_delay`
  defaults to 30s; raise it above the service's p99 request duration and keep
  blue targets registered for at least that long after setting its weight to 0.
- **Priority collision.** `rule_priority` must be unique on the listener or the
  apply fails without touching existing traffic rules.
- **Name collision.** Target group names are `<name_prefix>-blue` and
  `<name_prefix>-green`; a second stack using the same prefix in the same
  account/region fails at create time.

## Rollback

Set `blue_weight = 100` and `green_weight = 0` (or the inverse if green is the
known-good slot) and apply. The rule update is in place, no target groups are
recreated, and previously registered blue targets start receiving traffic again
as soon as the listener propagates the change. Revert the commit afterwards so
the next plan does not reintroduce the failed split.

## Layout

```
.
├── main.tf        # target groups, weighted listener rule, traffic-split check
├── variables.tf   # validated module inputs
├── outputs.tf     # slot ARNs, names, and active slot
├── versions.tf    # Terraform and provider constraints
├── examples/      # runnable ALB wiring example
├── README.md
├── LICENSE
└── .gitignore
```

## License

MIT, see [LICENSE](LICENSE).
