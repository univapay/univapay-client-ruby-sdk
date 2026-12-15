
# Subscription List

Paginated list of subscriptions.

*This model accepts additional fields of type Object.*

## Structure

`SubscriptionList`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `items` | [`Array[SubscriptionListItem]`](../../doc/models/subscription-list-item.md) | Optional | List of resources. |
| `has_more` | `TrueClass \| FalseClass` | Optional | Whether more results are available. |
| `total_hits` | `Integer` | Optional | Total number of matching resources. |
| `additional_properties` | `Hash[String, Object]` | Optional | - |

## Example

```ruby
subscription_list = SubscriptionList.new(
  items: [
    SubscriptionListItem.new(
      id: '11ef3410-aaaa-4bcd-8e1f-1a2b3c4d5e60',
      store_id: '11edf541-c42d-653c-8c3d-dfe0a55f95c0',
      transaction_token_id: '11ef3413-dddd-4ef0-b142-4d5e6f809193',
      amount: 1250,
      currency: 'USD',
      amount_formatted: 12.5,
      status: SubscriptionStatus::CURRENT,
      three_ds: SubscriptionThreeDs.new(
        mode: SubscriptionThreeDsMode::NORMAL,
        redirect_endpoint: nil,
        redirect_id: nil,
        additional_properties: {
          'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
        }
      ),
      subscription_plan: SubscriptionPlanSettings.new(
        plan_type: PlanSettingsType::FIXED_CYCLES,
        fixed_cycles: 12,
        fixed_cycle_amount: 112,
        additional_properties: {
          'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
        }
      ),
      merchant_name: '管理画面ガイド',
      store_name: '管理画面ガイド_TEST店舗',
      payment_type: 'card',
      next_payment_date: Date.iso8601('2024-07-26'),
      user_data: SubscriptionUserData.new(
        type: 'charge',
        cardholder_name: 'taro yamada',
        email: 'taro@test.com',
        brand: 'visa',
        gateway: 'gateway6',
        additional_properties: {
          'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
        }
      ),
      additional_properties: {
        'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
      }
    ),
    SubscriptionListItem.new(
      id: '11ef3411-bbbb-4cde-9f20-2b3c4d5e6f71',
      store_id: '22af6520-d53e-764d-9d4e-ef01b66fa6d1',
      transaction_token_id: '11ef3414-eeee-4f01-c253-5e6f80919204',
      amount: 30000,
      currency: 'JPY',
      amount_formatted: 30000,
      status: SubscriptionStatus::CURRENT,
      three_ds: SubscriptionThreeDs.new(
        mode: SubscriptionThreeDsMode::NORMAL,
        redirect_endpoint: nil,
        redirect_id: nil,
        additional_properties: {
          'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
        }
      ),
      installment_plan: SubscriptionInstallmentPlanResponse.new(
        plan_type: CombinedPlanType::FIXED_CYCLE_AMOUNT,
        fixed_cycles: nil,
        fixed_cycles_amount: 3000,
        additional_properties: {
          'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
        }
      ),
      merchant_name: '管理画面ガイド',
      store_name: '管理画面ガイド_Online店舗',
      payment_type: 'card',
      next_payment_date: Date.iso8601('2024-08-10'),
      user_data: SubscriptionUserData.new(
        type: 'charge',
        cardholder_name: 'hanako suzuki',
        email: 'hanako@test.com',
        brand: 'mastercard',
        gateway: 'gateway6',
        additional_properties: {
          'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
        }
      ),
      additional_properties: {
        'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
      }
    )
  ],
  has_more: false,
  total_hits: 2,
  additional_properties: {
    'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
  }
)
```

