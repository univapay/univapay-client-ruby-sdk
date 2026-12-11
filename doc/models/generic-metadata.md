
# Generic Metadata

A free-form dictionary for custom metadata (for example `order_id`). Reserved keys: `univapay-name` (consumer name) and `univapay-phone-number` (consumer phone number), passed to payment processors that require them (e.g., konbini, bank transfer). Values that look like numbers may be returned as numbers, even when sent as strings, so read every value as `GenericMetadataValue`.

*This model accepts additional fields of type [String | nil | Integer | Float | TrueClass | FalseClass | Array[String | FalseClass]](../../doc/models/containers/generic-metadata-value.md).*

## Structure

`GenericMetadata`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `order_id` | String \| nil \| Integer \| Float \| TrueClass \| FalseClass \| Array[String \| FalseClass] | Optional | Allowed values for metadata properties. Values may be a string, number, boolean, null, or an array of any of the above — but not a nested object; the server rejects metadata whose direct property values are JSON objects. |
| `univapay_name` | String \| nil \| Integer \| Float \| TrueClass \| FalseClass \| Array[String \| FalseClass] | Optional | Allowed values for metadata properties. Values may be a string, number, boolean, null, or an array of any of the above — but not a nested object; the server rejects metadata whose direct property values are JSON objects. |
| `univapay_phone_number` | String \| nil \| Integer \| Float \| TrueClass \| FalseClass \| Array[String \| FalseClass] | Optional | Allowed values for metadata properties. Values may be a string, number, boolean, null, or an array of any of the above — but not a nested object; the server rejects metadata whose direct property values are JSON objects. |
| `additional_properties` | Hash[String, String \| nil \| Integer \| Float \| TrueClass \| FalseClass \| Array[String \| FalseClass]] | Optional | Allowed values for metadata properties. Values may be a string, number, boolean, null, or an array of any of the above — but not a nested object; the server rejects metadata whose direct property values are JSON objects. |

## Example

```ruby
generic_metadata = GenericMetadata.new(
  order_id: '12345'
)
```

