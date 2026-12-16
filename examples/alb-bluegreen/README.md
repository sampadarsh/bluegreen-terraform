# ALB blue/green example

Root-module example that wires `bluegreen-terraform` to an existing ALB
listener and exposes the two target group ARNs for a deploy pipeline.

## Run

```bash
terraform init
terraform plan \
  -var vpc_id=vpc-0123456789abcdef0 \
  -var listener_arn=arn:aws:elasticloadbalancing:eu-north-1:123456789012:listener/app/example/abc123/def456
terraform apply \
  -var vpc_id=vpc-0123456789abcdef0 \
  -var listener_arn=arn:aws:elasticloadbalancing:eu-north-1:123456789012:listener/app/example/abc123/def456
```

## Cutover and rollback

1. Apply with the default `blue_weight = 100`, `green_weight = 0`. Register blue
   targets in `blue_target_group_arn`.
2. Register the candidate deployment in `green_target_group_arn` and wait until
   the targets are healthy.
3. Shift traffic with `-var green_weight=5 -var blue_weight=95`, then
   `50/50`, then `0/100`.
4. Roll back by setting `-var blue_weight=100 -var green_weight=0` and applying;
   only the listener rule changes.

## Blast radius

Creating the example adds one listener rule and two target groups in the given
VPC. It does not modify the listener's default action or any other rules.
Destroying it removes only those resources; deregister targets first if they
must keep serving elsewhere.
