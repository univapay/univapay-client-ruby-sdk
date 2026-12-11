
# Transaction Token Create Request

Request payload for creating a transaction token, which represents a payment method to charge against.

*This model accepts additional fields of type Object.*

## Structure

`TransactionTokenCreateRequest`

## Fields

| Name | Type | Tags | Description |
|  --- | --- | --- | --- |
| `payment_type` | [`TransactionTokenCreateRequestPaymentType`](../../doc/models/transaction-token-create-request-payment-type.md) | Required | Transaction Token Create Request Payment Type schema. |
| `type` | [`TransactionTokenCreateRequestType`](../../doc/models/transaction-token-create-request-type.md) | Required | Token type to create. The allowed values depend on `payment_type`: `card` and `konbini` accept all three types; `bank_transfer` accepts `one_time` and `recurring` only; `online`, `qr_scan` and `qr_merchant` accept `one_time` only. Any other combination is rejected with `INVALID_TOKEN_TYPE` on the `type` field. |
| `email` | `String` | Optional | Customer email address. |
| `usage_limit` | `String` | Optional | Usage limit applied to the token. |
| `ip_address` | `String` | Optional | Consumer's IPv4 address. **Required** when `data.brand` is `we_chat_online` and `data.call_method` is `web` or `http_get`. |
| `metadata` | [`TransactionTokenCreateRequestMetadata`](../../doc/models/transaction-token-create-request-metadata.md) | Optional | A free-form dictionary for custom metadata. |
| `data` | [TokenCreateCardData](../../doc/models/token-create-card-data.md) \| [TokenCreateKonbiniData](../../doc/models/token-create-konbini-data.md) \| [TokenCreateOnlineData](../../doc/models/token-create-online-data.md) \| [TokenCreateBankTransferData](../../doc/models/token-create-bank-transfer-data.md) \| [TokenCreateQrScanData](../../doc/models/token-create-qr-scan-data.md) \| [TokenCreateQrMerchantData](../../doc/models/token-create-qr-merchant-data.md) | Required | Transaction Token Create Request Data schema. |
| `additional_properties` | `Hash[String, Object]` | Optional | - |

## Example

```ruby
transaction_token_create_request = TransactionTokenCreateRequest.new(
  payment_type: TransactionTokenCreateRequestPaymentType::CARD,
  type: TransactionTokenCreateRequestType::ONE_TIME,
  data: TokenCreateCardData.new(
    card_number: '4242424242424242',
    exp_month: '12',
    exp_year: '2026',
    cardholder: 'cardholder4',
    cvv: 'cvv6',
    line1: 'line10',
    line2: 'line22',
    state: 'state6',
    additional_properties: {
      'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
    }
  ),
  email: 'user@example.com',
  usage_limit: 'daily',
  ip_address: '198.51.100.14',
  metadata: TransactionTokenCreateRequestMetadata.new(
    univapay_reference_id: 'ref-998877',
    univapay_customer_id: '0fd29949-07d5-4a91-8eaf-fbce0897d944',
    univapay_name: 'univapay-name8',
    univapay_phone_number: 'univapay-phone-number2',
    additional_properties: {
      'exampleAdditionalProperty' => 'String8'
    }
  ),
  additional_properties: {
    'exampleAdditionalProperty' => JSON.parse('{"key1":"val1","key2":"val2"}')
  }
)
```

