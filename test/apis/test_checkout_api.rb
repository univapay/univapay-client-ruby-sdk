# univapay_client_sdk
#
# This file was automatically generated for Univapay
# by APIMATIC v3.0 ( https://www.apimatic.io ).

require_relative 'api_test_base'

class CheckoutApiTest < ApiTestBase
  # Called only once for the class before any test has executed
  def setup
    setup_class
    @controller = @client.checkout
    @response_catcher = @controller.http_call_back
  end

  # Returns the merchant's checkout configuration: enabled payment methods and their limits, installment/subscription plan settings, convenience-store and bank-transfer settings, widget theme, and per-brand feature support. Resolved entirely from the bearer credential — takes no parameters.
  def test_get_checkout_info

    # Perform the API call through the SDK function
    result = @controller.get_checkout_info()

    # Test response code
    assert_equal(200, @response_catcher.response.status_code)
    # Test headers
    expected_headers = {}
    expected_headers['content-type'] = 'application/json; charset=utf-8'

    assert(ComparisonHelper.match_headers(expected_headers, @response_catcher.response.headers))

    # Test whether the captured response is as we expected
    refute_nil(result)
    expected_body = JSON.parse(
      '{"mode":"test","recurring_token_privilege":"none","name":"Test store","'\
      'card_configuration":{"enabled":true,"debit_enabled":true,"prepaid_enabl'\
      'ed":true,"debit_authorization_enabled":false,"prepaid_authorization_ena'\
      'bled":false,"only_direct_currency":false,"forbidden_card_brands":null,"'\
      'allowed_countries_by_ip":null,"foreign_cards_allowed":true,"fail_on_new'\
      '_email":null,"card_limit":null,"allow_empty_cvv":null,"allow_direct_tok'\
      'en_creation":true,"three_ds_required":false,"three_ds_address_required"'\
      ':false,"three_ds_phone_number_required":true},"subscription_configurati'\
      'on":{"enabled":true},"installments_configuration":{"enabled":true,"card'\
      '_processor":{"revolving":true,"fixed_cycle":true},"supported_payment_ty'\
      'pes":["card"],"min_charge_amount":{"amount":1000,"amount_formatted":100'\
      '0,"currency":"JPY"},"max_payout_period":"P2Y","only_with_processor":tru'\
      'e},"subscription_plan_configuration":{"enabled":true,"fixed_cycle":true'\
      ',"fixed_cycle_amount":true,"supported_payment_types":["card"],"min_char'\
      'ge_amount":null,"max_payout_period":null},"checkout_configuration":{"ec'\
      '_email":{"enabled":false},"ec_products":{"enabled":false}},"convenience'\
      '_configuration":{"enabled":true,"expiration":"PT720H","expiration_time_'\
      'shift":{"enabled":false}},"paidy_configuration":{"enabled":true},"paidy'\
      '_public_key":null,"logo_image":null,"theme":{"colors":{"main_background'\
      '":"#FFFFFF","secondary_background":"#F5F8FC","main_color":"#4C5F85","ma'\
      'in_text":"#FFFFFF","primary_text":"#4C5F85","secondary_text":"#4C5F85",'\
      '"base_text":"#4C5F85","body_background":"#FFFFFF"}},"recurring_card_cha'\
      'rge_cvv_confirmation":{"enabled":false,"threshold":null},"online_config'\
      'uration":{"enabled":true},"bank_transfer_configuration":{"enabled":true'\
      ',"match_amount":"disabled","expiration":"PT72H","expiration_time_shift"'\
      ':{"enabled":false},"virtual_bank_accounts_threshold":5,"virtual_bank_ac'\
      'counts_fetch_count":10,"default_extension_period":"PT168H","maximum_ext'\
      'ension_period":"PT168H","automatic_extension_enabled":false,"charge_req'\
      'uest_notification_enabled":false,"charge_request_canceled_notification_'\
      'enabled":false,"charge_expired_notification_enabled":false,"deposit_rec'\
      'eived_notification_enabled":false,"deposit_insufficient_notification_en'\
      'abled":false,"deposit_exceeded_notification_enabled":false,"extension_n'\
      'otification_enabled":false,"remind_notification_period":"PT168H","remin'\
      'd_notification_enabled":false},"supported_brands":[{"payment_type":"car'\
      'd","brand":"visa","card_brand":"visa","dynamic_info":false,"support_aut'\
      'h_capture":true,"requires_full_name":false,"requires_cvv":true,"countri'\
      'es_allowed":null,"supported_currencies":null,"cvv_auth":false,"installm'\
      'ent_capable":true,"mcp_capable":false,"mcp_only":false}]}'
    )
    received_body = JSON.parse(@response_catcher.response.raw_body)
    assert(ComparisonHelper.match_body(expected_body, received_body))
  end

end