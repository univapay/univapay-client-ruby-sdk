
# Bank Transfer Status Webhook Callback

Webhook envelope whose `data` payload is a BankTransferStatusData resource.

*This model accepts additional fields of type Object.*

## Structure

`BankTransferStatusWebhookCallback`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `event` | [`BankTransferEvent`](../../doc/models/bank-transfer-event.md) | Optional | Event type discriminator — always `bank_transfer_status_updated` for this callback. |
| `id` | `UUID \| String` | Optional | Unique ID of this webhook delivery. |
| `created_on` | `DateTime` | Optional | Timestamp when the event was fired. |
| `data` | [`BankTransferStatusData`](../../doc/models/bank-transfer-status-data.md) | Optional | Data payload for `bank_transfer_status_updated` webhook events. Contains the bank transfer extension fields inlined alongside amount and metadata. |
| `additional_properties` | `Hash[String, Object]` | Optional | - |

## Example

```ruby
bank_transfer_status_webhook_callback = BankTransferStatusWebhookCallback.new(
  event: BankTransferEvent::BANK_TRANSFER_STATUS_UPDATED,
  id: '11ef0000-0000-4000-8000-000000000001',
  created_on: DateTimeHelper.from_rfc3339('2026-04-09T07:35:50.000000Z'),
  data: BankTransferStatusData.new(
    id: '11ef0000-0000-4000-8000-000000000002',
    charge_id: '11ef0000-0000-4000-8000-000000000001',
    payment_status: BankTransferPaymentStatus::INSUFFICIENT,
    latest_deposit_date: DateTimeHelper.from_rfc3339('2026-04-09T07:35:50.000000Z'),
    created_on: DateTimeHelper.from_rfc3339('2026-04-09T07:35:50.000000Z'),
    latest_deposit_amount: 600,
    balance: 400,
    currency: 'JPY',
    amount: 1000,
    amount_difference: -400,
    token_metadata: GenericMetadata.new(
      order_id: '12345'
    ),
    charge_metadata: GenericMetadata.new(
      order_id: 'order_12345'
    )
  )
)
```

