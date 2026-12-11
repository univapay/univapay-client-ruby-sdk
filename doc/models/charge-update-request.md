
# Charge Update Request

Request payload for updating charge metadata.

*This model accepts additional fields of type Object.*

## Structure

`ChargeUpdateRequest`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `metadata` | [`GenericMetadata`](../../doc/models/generic-metadata.md) | Optional | A free-form dictionary for custom metadata (for example `order_id`). Reserved keys: `univapay-name` (consumer name) and `univapay-phone-number` (consumer phone number), passed to payment processors that require them (e.g., konbini, bank transfer). Values that look like numbers may be returned as numbers, even when sent as strings, so read every value as `GenericMetadataValue`. |
| `additional_properties` | `Hash[String, Object]` | Optional | - |

## Example

```ruby
charge_update_request = ChargeUpdateRequest.new(
  metadata: GenericMetadata.new(
    order_id: '12347'
  )
)
```

