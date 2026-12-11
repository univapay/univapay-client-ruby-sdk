
# Subscription

The Subscription object represents a recurring payment schedule.

*This model accepts additional fields of type Object.*

## Structure

`Subscription`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `id` | `UUID \| String` | Optional | Unique identifier. |
| `store_id` | `UUID \| String` | Optional | Store identifier. |
| `transaction_token_id` | `UUID \| String` | Optional | Transaction token identifier. |
| `amount` | `Integer` | Optional | Amount in the smallest currency unit. |
| `currency` | `String` | Optional | ISO-4217 currency code. |
| `amount_formatted` | `Float` | Optional | Amount formatted for display. |
| `initial_amount` | `Integer` | Optional | Initial amount in the smallest currency unit. |
| `initial_amount_formatted` | `Float` | Optional | Initial amount formatted for display. |
| `subsequent_cycles_start` | `DateTime` | Optional | Timestamp when recurring cycles begin. |
| `schedule_settings` | [`SubscriptionScheduleSettings`](../../doc/models/subscription-schedule-settings.md) | Optional | Schedule settings applied to a subscription. |
| `only_direct_currency` | `TrueClass \| FalseClass` | Optional | Whether only direct currency processing is allowed. |
| `first_charge_capture_after` | `String` | Optional | ISO-8601 Duration (e.g., P3D). |
| `first_charge_authorization_only` | `TrueClass \| FalseClass` | Optional | Whether the first charge is authorization-only. |
| `status` | [`SubscriptionStatus`](../../doc/models/subscription-status.md) | Optional | Subscription Status schema. |
| `metadata` | [`GenericMetadata`](../../doc/models/generic-metadata.md) | Optional | A free-form dictionary for custom metadata (for example `order_id`). Reserved keys: `univapay-name` (consumer name) and `univapay-phone-number` (consumer phone number), passed to payment processors that require them (e.g., konbini, bank transfer). Values that look like numbers may be returned as numbers, even when sent as strings, so read every value as `GenericMetadataValue`. |
| `mode` | [`ChargeMode`](../../doc/models/charge-mode.md) | Optional | Charge Mode schema. |
| `created_on` | `DateTime` | Optional | Timestamp when the resource was created. |
| `three_ds` | [`SubscriptionThreeDs`](../../doc/models/subscription-three-ds.md) | Optional | 3-D Secure configuration and redirect details applied to the subscription's payments. |
| `period` | [`SubscriptionPeriod`](../../doc/models/subscription-period.md) | Optional | Subscription Period schema. |
| `cyclical_period` | `String` | Optional | ISO-8601 Duration for a custom billing frequency (e.g., P3D, P1M), returned instead of `period` when the subscription uses a custom cycle length rather than one of the fixed period presets. Mutually exclusive with `period` — exactly one of the two is present. |
| `next_payment` | [`SubscriptionNextPayment`](../../doc/models/subscription-next-payment.md) | Optional | Next scheduled payment details for a subscription. |
| `cycles_left` | `Integer` | Optional | Number of remaining billing cycles before the subscription completes. Only present for cycle-limited plans (`subscription_plan` or `installment_plan`); `null` for indefinite subscriptions.<br><br>**Constraints**: `>= 0` |
| `subscription_plan` | [`SubscriptionPlanSettings`](../../doc/models/subscription-plan-settings.md) | Optional | Configuration for limited-cycle subscriptions (Univapay side). |
| `installment_plan` | [`SubscriptionInstallmentPlanResponse`](../../doc/models/subscription-installment-plan-response.md) | Optional | Installment plan applied to the subscription, as returned by the API. Covers both card-network installment plans (`revolving`, `fixed_cycles`) and legacy fixed-amount installment plans (`fixed_cycle_amount`). |
| `charge_id` | `UUID \| String` | Optional | Identifier of the charge associated with the subscription's installment plan. Only present when `installment_plan` is set. |
| `amount_left` | `Integer` | Optional | Remaining amount to be charged over the life of the plan, in the smallest currency unit. Only present for cycle-limited plans.<br><br>**Constraints**: `>= 0` |
| `amount_left_formatted` | `Float` | Optional | `amount_left` formatted for display. |
| `additional_properties` | `Hash[String, Object]` | Optional | - |

## Example

```ruby
subscription = Subscription.new(
  id: '11ef335e-9aa5-c54a-8313-7f9847da313a',
  store_id: '11edf541-c42d-653c-8c3d-dfe0a55f95c0',
  transaction_token_id: '11ef32a7-3a71-8662-803f-1bc27702eeec',
  amount: 1250,
  currency: 'USD',
  amount_formatted: 12.5,
  schedule_settings: SubscriptionScheduleSettings.new(
    start_on: Date.iso8601('2016-03-13'),
    zone_id: 'zone_id8',
    preserve_end_of_month: false,
    retry_interval: 'retry_interval2',
    termination_mode: SubscriptionTerminationMode::IMMEDIATE,
    additional_properties: {
      'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
    }
  ),
  only_direct_currency: false,
  first_charge_authorization_only: false,
  status: SubscriptionStatus::CURRENT,
  metadata: GenericMetadata.new(
    order_id: '12345',
    univapay_name: 'String9',
    univapay_phone_number: 'String3',
    additional_properties: {
      'exampleAdditionalProperty' => 'String4'
    }
  ),
  mode: ChargeMode::LIVE,
  created_on: DateTimeHelper.from_rfc3339('2024-06-26T01:51:28.627023Z'),
  three_ds: SubscriptionThreeDs.new(
    mode: SubscriptionThreeDsMode::NORMAL,
    redirect_endpoint: 'redirect_endpoint8',
    redirect_id: '000023a4-0000-0000-0000-000000000000',
    additional_properties: {
      'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
    }
  ),
  period: SubscriptionPeriod::MONTHLY,
  next_payment: SubscriptionNextPayment.new(
    id: '00000110-0000-0000-0000-000000000000',
    due_date: Date.iso8601('2016-03-13'),
    zone_id: 'zone_id8',
    amount: 126,
    currency: 'currency8',
    additional_properties: {
      'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
    }
  ),
  subscription_plan: SubscriptionPlanSettings.new(
    plan_type: PlanSettingsType::FIXED_CYCLES,
    fixed_cycles: 46,
    fixed_cycle_amount: 112,
    additional_properties: {
      'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
    }
  ),
  installment_plan: SubscriptionInstallmentPlanResponse.new(
    plan_type: CombinedPlanType::FIXED_CYCLES,
    fixed_cycles: CombinedInstallmentFixedCycles::CYCLES_12,
    fixed_cycles_amount: 198,
    additional_properties: {
      'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
    }
  ),
  additional_properties: {
    'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
  }
)
```

