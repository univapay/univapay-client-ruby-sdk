
# Subscription Plan Settings

Configuration for limited-cycle subscriptions (Univapay side).

*This model accepts additional fields of type Object.*

## Structure

`SubscriptionPlanSettings`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `plan_type` | [`PlanSettingsType`](../../doc/models/plan-settings-type.md) | Optional | Plan type selector. |
| `fixed_cycles` | `Integer` | Optional | Number of cycles for fixed_cycles plan. |
| `fixed_cycle_amount` | `Integer` | Optional | Amount charged in each cycle for the fixed_cycle_amount plan. The subscription `amount` is the plan total. |
| `additional_properties` | `Hash[String, Object]` | Optional | - |

## Example

```ruby
subscription_plan_settings = SubscriptionPlanSettings.new
```

