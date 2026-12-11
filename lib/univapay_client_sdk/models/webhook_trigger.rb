# univapay_client_sdk
#
# This file was automatically generated for Univapay
# by APIMATIC v3.0 ( https://www.apimatic.io ).

module UnivapayClientSdk
  # Event type that triggers a webhook notification.
  class WebhookTrigger
    WEBHOOK_TRIGGER = [
      # `token_created` event.
      TOKEN_CREATED = 'token_created'.freeze,

      # `token_updated` event.
      TOKEN_UPDATED = 'token_updated'.freeze,

      # `token_three_ds_updated` event.
      TOKEN_THREE_D_S_UPDATED = 'token_three_ds_updated'.freeze,

      # `token_cvv_auth_updated` event.
      TOKEN_CVV_AUTH_UPDATED = 'token_cvv_auth_updated'.freeze,

      # `token_cvv_auth_check_updated` event.
      TOKEN_CVV_AUTH_CHECK_UPDATED = 'token_cvv_auth_check_updated'.freeze,

      # `token_replaced` event.
      TOKEN_REPLACED = 'token_replaced'.freeze,

      # `charge_updated` event.
      CHARGE_UPDATED = 'charge_updated'.freeze,

      # `charge_finished` event.
      CHARGE_FINISHED = 'charge_finished'.freeze,

      # `refund_finished` event.
      REFUND_FINISHED = 'refund_finished'.freeze,

      # `cancel_finished` event.
      CANCEL_FINISHED = 'cancel_finished'.freeze,

      # `customs_declaration_finished` event.
      CUSTOMS_DECLARATION_FINISHED = 'customs_declaration_finished'.freeze,

      # `recurring_token_deleted` event.
      RECURRING_TOKEN_DELETED = 'recurring_token_deleted'.freeze,

      # `bank_transfer_status_updated` event.
      BANK_TRANSFER_STATUS_UPDATED = 'bank_transfer_status_updated'.freeze,

      # `subscription_created` event.
      SUBSCRIPTION_CREATED = 'subscription_created'.freeze,

      # `subscription_payment` event.
      SUBSCRIPTION_PAYMENT = 'subscription_payment'.freeze,

      # `subscription_completed` event.
      SUBSCRIPTION_COMPLETED = 'subscription_completed'.freeze,

      # `subscription_failure` event.
      SUBSCRIPTION_FAILURE = 'subscription_failure'.freeze,

      # `subscription_canceled` event.
      SUBSCRIPTION_CANCELED = 'subscription_canceled'.freeze,

      # `subscription_suspended` event.
      SUBSCRIPTION_SUSPENDED = 'subscription_suspended'.freeze
    ].freeze

    def self.validate(value)
      return false if value.nil?

      WEBHOOK_TRIGGER.include?(value)
    end

    def self.from_value(value, default_value = TOKEN_CREATED)
      return default_value if value.nil?

      str = value.to_s.strip

      case str.downcase
      when 'token_created' then TOKEN_CREATED
      when 'token_updated' then TOKEN_UPDATED
      when 'token_three_d_s_updated' then TOKEN_THREE_D_S_UPDATED
      when 'token_cvv_auth_updated' then TOKEN_CVV_AUTH_UPDATED
      when 'token_cvv_auth_check_updated' then TOKEN_CVV_AUTH_CHECK_UPDATED
      when 'token_replaced' then TOKEN_REPLACED
      when 'charge_updated' then CHARGE_UPDATED
      when 'charge_finished' then CHARGE_FINISHED
      when 'refund_finished' then REFUND_FINISHED
      when 'cancel_finished' then CANCEL_FINISHED
      when 'customs_declaration_finished' then CUSTOMS_DECLARATION_FINISHED
      when 'recurring_token_deleted' then RECURRING_TOKEN_DELETED
      when 'bank_transfer_status_updated' then BANK_TRANSFER_STATUS_UPDATED
      when 'subscription_created' then SUBSCRIPTION_CREATED
      when 'subscription_payment' then SUBSCRIPTION_PAYMENT
      when 'subscription_completed' then SUBSCRIPTION_COMPLETED
      when 'subscription_failure' then SUBSCRIPTION_FAILURE
      when 'subscription_canceled' then SUBSCRIPTION_CANCELED
      when 'subscription_suspended' then SUBSCRIPTION_SUSPENDED
      else
        default_value
      end
    end
  end
end
