# univapay_client_sdk
#
# This file was automatically generated for Univapay
# by APIMATIC v3.0 ( https://www.apimatic.io ).

module UnivapayClientSdk
  # Why the cancel was created. Set by the platform; merchants cannot set it.
  # `expired`: The authorization was not captured before it expired, so the
  # platform canceled the charge automatically. `customer_request`: The cancel
  # was recorded as requested by the customer.
  class CancelReason
    CANCEL_REASON = [
      # TODO: Write general description for EXPIRED
      EXPIRED = 'expired'.freeze,

      # TODO: Write general description for CUSTOMER_REQUEST
      CUSTOMER_REQUEST = 'customer_request'.freeze
    ].freeze

    def self.validate(value)
      return false if value.nil?

      CANCEL_REASON.include?(value)
    end

    def self.from_value(value, default_value = EXPIRED)
      return default_value if value.nil?

      str = value.to_s.strip

      case str.downcase
      when 'expired' then EXPIRED
      when 'customer_request' then CUSTOMER_REQUEST
      else
        default_value
      end
    end
  end
end
