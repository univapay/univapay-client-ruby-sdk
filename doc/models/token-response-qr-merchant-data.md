
# Token Response Qr Merchant Data

Token Response Qr Merchant Data schema.

*This model accepts additional fields of type Object.*

## Structure

`TokenResponseQrMerchantData`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `qr_image_url` | `String` | Required | QR code payload for the consumer to scan. |
| `brand` | `String` | Optional | The QR-MPM brand this code was generated for. |
| `additional_properties` | `Hash[String, Object]` | Optional | - |

## Example

```ruby
token_response_qr_merchant_data = TokenResponseQrMerchantData.new(
  qr_image_url: '71001234567890202604141200450',
  brand: 'pay_pay_merchant'
)
```

