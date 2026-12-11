# Custom test (not auto-generated): pins the store-scoped convenience calls on
# UnivapayClientSdk::Client for Refunds, Cancels and Subscriptions -- the
# shortcuts that read the store id from the configured App Token instead of
# making the caller pass (and persist) one.
#
# `client.get_charge(charge_id)` was the first of these and has its own file,
# test_client_get_charge.rb, which spells out the contract in prose. This file
# holds that same contract to the other fifty shortcuts, and is written as
# one table rather than twenty-six near-identical test methods so that a new
# shortcut is one row, and so that no shortcut can quietly be given weaker
# coverage than its neighbours.
#
# Two things are guarded, exactly as in test_client_get_charge.rb.
#
# First the *guard*: when the configured token carries no usable `store_id`, the
# call must fail before a request is built. Interpolating a missing id would
# send /stores//... -- a confusing 4xx instead of a clear client-side failure --
# so the failure cases assert not just the raise but that the controller was
# never reached.
#
# Second the *delegation*: on the happy path each shortcut must behave exactly
# like its controller counterpart, forwarding every argument in order and
# returning the response untouched. Ruby takes the optional arguments as
# keywords, so the recorder captures positional and keyword arguments
# separately and both are asserted -- a shortcut that flattened a keyword into a
# positional would change the call it makes.
#
# `list_subscription_charges` is the one shortcut whose endpoint is scoped by
# both a merchant and a store, so it is the only one that resolves two ids and
# the only one with a merchant-guard case of its own.
#
# Everything is synthetic and offline -- no network, no real credential: the
# controller method is replaced with a recorder, the same trick
# test_client_get_charge.rb uses.
#
# This table mirrors clientStoreShortcuts.test.ts; keep the rows aligned when
# porting to the remaining SDKs.

require 'base64'
require 'json'
require 'minitest/autorun'
require 'univapay_client_sdk'

class ClientStoreShortcutsTest < Minitest::Test
  include UnivapayClientSdk

  MERCHANT_ID = '11ec8e24-0ecf-2c5a-923c-331b915dc311'
  STORE_ID = '11ec8e24-b133-6c68-b54d-971717202e9b'
  CHARGE_ID = '11ec8e24-c5f5-6f2e-b9b0-1f4d3c6a9e10'
  REFUND_ID = '11ec8e24-d1a0-7b3f-8c21-2e5f4d7b0a22'
  CANCEL_ID = '11ec8e24-e2b1-8c40-9d32-3f605e8c1b33'
  SUBSCRIPTION_ID = '11ec8e24-f3c2-9d51-ae43-406f1f9d2c44'
  PAYMENT_ID = '11ec8e24-04d3-ae62-bf54-5170209e3d55'
  CUSTOMS_ID = '11ec8e24-15e4-bf73-c065-628131af4e66'

  # Distinct sentinel values per parameter, so a shortcut that forwards its
  # arguments in the wrong order fails instead of coincidentally matching.
  LIMIT = 20
  CURSOR = 'cursor-1'
  DIRECTION = 'asc'
  METADATA = 'metadata-query'
  SEARCH = 'search-term'
  STATUS = 'current'
  MODE = 'test'
  IDEMPOTENCY_KEY = 'idempotency-key-1'
  MAX_ATTEMPTS = 3

  # Bodies are inert: the controller is a recorder, so nothing serialises them.
  # Only their identity matters -- each must arrive as the same object.
  REFUND_BODY = Object.new
  REFUND_PATCH = Object.new
  CANCEL_BODY = Object.new
  CANCEL_PATCH = Object.new
  SUBSCRIPTION_PATCH = Object.new
  SIMULATION_BODY = Object.new
  PAYMENT_PATCH = Object.new
  TOKEN_PATCH = Object.new
  SUSPEND_BODY = Object.new
  CHARGE_PATCH = Object.new
  CAPTURE_BODY = Object.new
  CUSTOMS_BODY = Object.new
  CUSTOMS_PATCH = Object.new
  LAST_FOUR = '4242'
  TOKEN_ID = '11ec8e24-3706-d195-e287-84a353c16088'
  WEBHOOK_ID = '11ec8e24-4817-e2a6-f398-95b464d27199'
  CUSTOMER_ID = 'customer-1'
  BODY_OBJ = Object.new

  RESPONSE = Object.new

  # Builds a JWT carrying claims. Header and signature are inert.
  def jwt(claims)
    encode = lambda do |bytes|
      Base64.urlsafe_encode64(bytes, padding: false)
    end
    "#{encode.call('{"alg":"HS256","typ":"JWT"}')}." \
      "#{encode.call(JSON.generate(claims))}.c2ln"
  end

  def store_token
    jwt('merchant_id' => MERCHANT_ID, 'store_id' => STORE_ID)
  end

  def merchant_token
    jwt('merchant_id' => MERCHANT_ID)
  end

  # A store scope with no merchant -- only list_subscription_charges notices.
  def store_only_token
    jwt('store_id' => STORE_ID)
  end

  def client_with(jwt_token)
    credentials =
      if jwt_token.nil?
        nil
      else
        BearerAuthCredentials.new(secret_key: 'not-a-real-secret', jwt_token: jwt_token)
      end
    Client.new(bearer_auth_credentials: credentials)
  end

  # Replaces the controller call with a recorder, so no HTTP is issued.
  #
  # Captures positional and keyword arguments separately: Ruby's controllers
  # take their optional parameters as keywords, and a shortcut that turned one
  # into a positional would be making a different call.
  def watching(client, accessor, method)
    calls = []
    controller = client.public_send(accessor)
    controller.define_singleton_method(method) do |*args, **kwargs|
      calls << { args: args, kwargs: kwargs, receiver: self }
      RESPONSE
    end
    calls
  end

  # Every store-scoped shortcut, with the controller call it must produce.
  #
  # Each row is [accessor, method, invocation, expected positional args,
  # expected keyword args]. The expected positional list always begins with
  # STORE_ID -- the id the shortcut resolved from the token and the caller never
  # passed -- except list_subscription_charges, whose endpoint is scoped by
  # merchant *and* store.
  def shortcuts
    {
      # -- Refunds ------------------------------------------------------------
      'list_refunds' => [
        :refunds, :list_refunds,
        ->(c) { c.list_refunds(CHARGE_ID, limit: LIMIT, cursor: CURSOR,
                               cursor_direction: DIRECTION, metadata: METADATA) },
        [STORE_ID, CHARGE_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION, metadata: METADATA }
      ],
      'create_refund' => [
        :refunds, :create_refund,
        ->(c) { c.create_refund(CHARGE_ID, REFUND_BODY, idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, CHARGE_ID, REFUND_BODY],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'get_refund' => [
        :refunds, :get_refund,
        ->(c) { c.get_refund(CHARGE_ID, REFUND_ID, polling: true) },
        [STORE_ID, CHARGE_ID, REFUND_ID],
        { polling: true }
      ],
      'update_refund' => [
        :refunds, :update_refund,
        ->(c) { c.update_refund(CHARGE_ID, REFUND_ID, REFUND_PATCH,
                                idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, CHARGE_ID, REFUND_ID, REFUND_PATCH],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'poll_refund' => [
        :refunds, :poll_refund,
        ->(c) { c.poll_refund(CHARGE_ID, REFUND_ID, max_attempts: MAX_ATTEMPTS) },
        [STORE_ID, CHARGE_ID, REFUND_ID],
        { max_attempts: MAX_ATTEMPTS }
      ],

      # -- Cancels ------------------------------------------------------------
      'list_cancels' => [
        :cancels, :list_cancels,
        ->(c) { c.list_cancels(CHARGE_ID, limit: LIMIT, cursor: CURSOR,
                               cursor_direction: DIRECTION) },
        [STORE_ID, CHARGE_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'create_cancel' => [
        :cancels, :create_cancel,
        ->(c) { c.create_cancel(CHARGE_ID, idempotency_key: IDEMPOTENCY_KEY,
                                body: CANCEL_BODY) },
        [STORE_ID, CHARGE_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: CANCEL_BODY }
      ],
      'get_cancel' => [
        :cancels, :get_cancel,
        ->(c) { c.get_cancel(CHARGE_ID, CANCEL_ID, polling: true) },
        [STORE_ID, CHARGE_ID, CANCEL_ID],
        { polling: true }
      ],
      'update_cancel' => [
        :cancels, :update_cancel,
        ->(c) { c.update_cancel(CHARGE_ID, CANCEL_ID, CANCEL_PATCH,
                                idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, CHARGE_ID, CANCEL_ID, CANCEL_PATCH],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'poll_cancel' => [
        :cancels, :poll_cancel,
        ->(c) { c.poll_cancel(CHARGE_ID, CANCEL_ID, max_attempts: MAX_ATTEMPTS) },
        [STORE_ID, CHARGE_ID, CANCEL_ID],
        { max_attempts: MAX_ATTEMPTS }
      ],

      # -- Subscriptions ------------------------------------------------------
      'list_store_subscriptions' => [
        :subscriptions, :list_store_subscriptions,
        ->(c) { c.list_store_subscriptions(search: SEARCH, status: STATUS, mode: MODE,
                                           limit: LIMIT, cursor: CURSOR,
                                           cursor_direction: DIRECTION) },
        [STORE_ID],
        { search: SEARCH, status: STATUS, mode: MODE, limit: LIMIT,
          cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'simulate_store_subscription_plan' => [
        :subscriptions, :simulate_store_subscription_plan,
        ->(c) { c.simulate_store_subscription_plan(idempotency_key: IDEMPOTENCY_KEY,
                                                   body: SIMULATION_BODY) },
        [STORE_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: SIMULATION_BODY }
      ],
      'get_subscription' => [
        :subscriptions, :get_subscription,
        ->(c) { c.get_subscription(SUBSCRIPTION_ID, polling: true) },
        [STORE_ID, SUBSCRIPTION_ID],
        { polling: true }
      ],
      'update_subscription' => [
        :subscriptions, :update_subscription,
        ->(c) { c.update_subscription(SUBSCRIPTION_ID, idempotency_key: IDEMPOTENCY_KEY,
                                      body: SUBSCRIPTION_PATCH) },
        [STORE_ID, SUBSCRIPTION_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: SUBSCRIPTION_PATCH }
      ],
      'cancel_subscription' => [
        :subscriptions, :cancel_subscription,
        ->(c) { c.cancel_subscription(SUBSCRIPTION_ID) },
        [STORE_ID, SUBSCRIPTION_ID],
        {}
      ],
      'list_subscription_payments' => [
        :subscriptions, :list_subscription_payments,
        ->(c) { c.list_subscription_payments(SUBSCRIPTION_ID, limit: LIMIT,
                                             cursor: CURSOR,
                                             cursor_direction: DIRECTION) },
        [STORE_ID, SUBSCRIPTION_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'get_subscription_payment' => [
        :subscriptions, :get_subscription_payment,
        ->(c) { c.get_subscription_payment(SUBSCRIPTION_ID, PAYMENT_ID) },
        [STORE_ID, SUBSCRIPTION_ID, PAYMENT_ID],
        {}
      ],
      'update_subscription_payment' => [
        :subscriptions, :update_subscription_payment,
        ->(c) { c.update_subscription_payment(SUBSCRIPTION_ID, PAYMENT_ID, PAYMENT_PATCH,
                                              idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, SUBSCRIPTION_ID, PAYMENT_ID, PAYMENT_PATCH],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'get_subscription_latest_charge' => [
        :subscriptions, :get_subscription_latest_charge,
        ->(c) { c.get_subscription_latest_charge(SUBSCRIPTION_ID) },
        [STORE_ID, SUBSCRIPTION_ID],
        {}
      ],
      # The only endpoint scoped by merchant *and* store.
      'list_subscription_charges' => [
        :subscriptions, :list_subscription_charges,
        ->(c) { c.list_subscription_charges(SUBSCRIPTION_ID, limit: LIMIT, cursor: CURSOR,
                                            cursor_direction: DIRECTION) },
        [MERCHANT_ID, STORE_ID, SUBSCRIPTION_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'list_charges_for_subscription_payment' => [
        :subscriptions, :list_charges_for_subscription_payment,
        ->(c) { c.list_charges_for_subscription_payment(SUBSCRIPTION_ID, PAYMENT_ID,
                                                        limit: LIMIT, cursor: CURSOR,
                                                        cursor_direction: DIRECTION) },
        [STORE_ID, SUBSCRIPTION_ID, PAYMENT_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'suspend_subscription' => [
        :subscriptions, :suspend_subscription,
        ->(c) { c.suspend_subscription(SUBSCRIPTION_ID, idempotency_key: IDEMPOTENCY_KEY,
                                       body: SUSPEND_BODY) },
        [STORE_ID, SUBSCRIPTION_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: SUSPEND_BODY }
      ],
      'unsuspend_subscription' => [
        :subscriptions, :unsuspend_subscription,
        ->(c) { c.unsuspend_subscription(SUBSCRIPTION_ID,
                                         idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, SUBSCRIPTION_ID],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'update_subscription_token' => [
        :subscriptions, :update_subscription_token,
        ->(c) { c.update_subscription_token(SUBSCRIPTION_ID, TOKEN_PATCH,
                                            idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, SUBSCRIPTION_ID, TOKEN_PATCH],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'poll_subscription' => [
        :subscriptions, :poll_subscription,
        ->(c) { c.poll_subscription(SUBSCRIPTION_ID, max_attempts: MAX_ATTEMPTS) },
        [STORE_ID, SUBSCRIPTION_ID],
        { max_attempts: MAX_ATTEMPTS }
      ],

      # -- Charges ------------------------------------------------------------
      # Charges are otherwise out of scope here -- get_charge already had its
      # shortcut -- but leaving poll_charge as the one poll helper without one
      # would be a gap callers would trip over.
      # -- Charges (các operation store-scoped còn lại) ----------------------
      'list_store_charges' => [
        :charges, :list_store_charges,
        ->(c) { c.list_store_charges(limit: LIMIT, cursor: CURSOR,
                                     cursor_direction: DIRECTION,
                                     last_four: LAST_FOUR) },
        [STORE_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION,
          last_four: LAST_FOUR, name: nil, exp_month: nil, exp_year: nil,
          from: nil, to: nil, email: nil, phone: nil, amount_from: nil,
          amount_to: nil, currency: nil, mode: nil, metadata: nil,
          transaction_token_id: nil }
      ],
      'update_charge' => [
        :charges, :update_charge,
        ->(c) { c.update_charge(CHARGE_ID, idempotency_key: IDEMPOTENCY_KEY,
                                body: CHARGE_PATCH) },
        [STORE_ID, CHARGE_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: CHARGE_PATCH }
      ],
      'capture_charge' => [
        :charges, :capture_charge,
        ->(c) { c.capture_charge(CHARGE_ID, idempotency_key: IDEMPOTENCY_KEY,
                                 body: CAPTURE_BODY) },
        [STORE_ID, CHARGE_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: CAPTURE_BODY }
      ],
      'get_charge_issuer_token' => [
        :charges, :get_charge_issuer_token,
        ->(c) { c.get_charge_issuer_token(CHARGE_ID) },
        [STORE_ID, CHARGE_ID],
        {}
      ],
      'get_charge_three_ds_issuer_token' => [
        :charges, :get_charge_three_ds_issuer_token,
        ->(c) { c.get_charge_three_ds_issuer_token(CHARGE_ID) },
        [STORE_ID, CHARGE_ID],
        {}
      ],
      'list_bank_transfer_ledgers' => [
        :charges, :list_bank_transfer_ledgers,
        ->(c) { c.list_bank_transfer_ledgers(CHARGE_ID) },
        [STORE_ID, CHARGE_ID],
        {}
      ],
      'create_customs_declaration' => [
        :charges, :create_customs_declaration,
        ->(c) { c.create_customs_declaration(CHARGE_ID, CUSTOMS_BODY,
                                             idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, CHARGE_ID, CUSTOMS_BODY],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'get_customs_declaration' => [
        :charges, :get_customs_declaration,
        ->(c) { c.get_customs_declaration(CHARGE_ID, CUSTOMS_ID, polling: true) },
        [STORE_ID, CHARGE_ID, CUSTOMS_ID],
        { polling: true }
      ],
      'patch_customs_declaration' => [
        :charges, :patch_customs_declaration,
        ->(c) { c.patch_customs_declaration(CHARGE_ID, CUSTOMS_ID, CUSTOMS_PATCH,
                                            idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, CHARGE_ID, CUSTOMS_ID, CUSTOMS_PATCH],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'list_store_transaction_tokens' => [
        :transaction_tokens, :list_store_transaction_tokens,
        ->(c) { c.list_store_transaction_tokens(search: SEARCH, customer_id: CUSTOMER_ID, type: nil, mode: nil, active: true, limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION) },
        [STORE_ID],
        { search: SEARCH, customer_id: CUSTOMER_ID, type: nil, mode: nil, active: true, limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'get_transaction_token' => [
        :transaction_tokens, :get_transaction_token,
        ->(c) { c.get_transaction_token(TOKEN_ID, polling: true) },
        [STORE_ID, TOKEN_ID],
        { polling: true }
      ],
      'update_transaction_token' => [
        :transaction_tokens, :update_transaction_token,
        ->(c) { c.update_transaction_token(TOKEN_ID, idempotency_key: IDEMPOTENCY_KEY, body: BODY_OBJ) },
        [STORE_ID, TOKEN_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: BODY_OBJ }
      ],
      'delete_transaction_token' => [
        :transaction_tokens, :delete_transaction_token,
        ->(c) { c.delete_transaction_token(TOKEN_ID) },
        [STORE_ID, TOKEN_ID],
        {}
      ],
      'enable_token_three_ds' => [
        :transaction_tokens, :enable_token_three_ds,
        ->(c) { c.enable_token_three_ds(TOKEN_ID, idempotency_key: IDEMPOTENCY_KEY, body: BODY_OBJ) },
        [STORE_ID, TOKEN_ID],
        { idempotency_key: IDEMPOTENCY_KEY, body: BODY_OBJ }
      ],
      'disable_token_three_ds' => [
        :transaction_tokens, :disable_token_three_ds,
        ->(c) { c.disable_token_three_ds(TOKEN_ID) },
        [STORE_ID, TOKEN_ID],
        {}
      ],
      'get_token_three_ds_issuer_token' => [
        :transaction_tokens, :get_token_three_ds_issuer_token,
        ->(c) { c.get_token_three_ds_issuer_token(TOKEN_ID) },
        [STORE_ID, TOKEN_ID],
        {}
      ],
      'list_webhooks' => [
        :webhooks, :list_webhooks,
        ->(c) { c.list_webhooks(limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION, active: true) },
        [STORE_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION, active: true }
      ],
      'create_webhook' => [
        :webhooks, :create_webhook,
        ->(c) { c.create_webhook(BODY_OBJ, idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, BODY_OBJ],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'get_webhook' => [
        :webhooks, :get_webhook,
        ->(c) { c.get_webhook(WEBHOOK_ID) },
        [STORE_ID, WEBHOOK_ID],
        {}
      ],
      'update_webhook' => [
        :webhooks, :update_webhook,
        ->(c) { c.update_webhook(WEBHOOK_ID, BODY_OBJ, idempotency_key: IDEMPOTENCY_KEY) },
        [STORE_ID, WEBHOOK_ID, BODY_OBJ],
        { idempotency_key: IDEMPOTENCY_KEY }
      ],
      'delete_webhook' => [
        :webhooks, :delete_webhook,
        ->(c) { c.delete_webhook(WEBHOOK_ID) },
        [STORE_ID, WEBHOOK_ID],
        {}
      ],
      'list_webhook_events' => [
        :webhooks, :list_webhook_events,
        ->(c) { c.list_webhook_events(WEBHOOK_ID, limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION) },
        [STORE_ID, WEBHOOK_ID],
        { limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'list_store_transaction_history' => [
        :transaction_history, :list_store_transaction_history,
        ->(c) { c.list_store_transaction_history(mode: nil, short_id: nil, from: nil, to: nil, status: nil, type: nil, search: SEARCH, email: nil, id: nil, metadata: METADATA, card_exp: nil, card_last_four: nil, cardholder: nil, card_brand: nil, brand: nil, brands: nil, currency: nil, service_provider: nil, service_providers: nil, gateway_transaction_id: nil, bank_transfer_payment_statuses: nil, bank_transfer_latest_deposit_date_from: nil, bank_transfer_latest_deposit_date_to: nil, limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION) },
        [STORE_ID],
        { mode: nil, short_id: nil, from: nil, to: nil, status: nil, type: nil, search: SEARCH, email: nil, id: nil, metadata: METADATA, card_exp: nil, card_last_four: nil, cardholder: nil, card_brand: nil, brand: nil, brands: nil, currency: nil, service_provider: nil, service_providers: nil, gateway_transaction_id: nil, bank_transfer_payment_statuses: nil, bank_transfer_latest_deposit_date_from: nil, bank_transfer_latest_deposit_date_to: nil, limit: LIMIT, cursor: CURSOR, cursor_direction: DIRECTION }
      ],
      'create_customer_id' => [
        :stores, :create_customer_id,
        ->(c) { c.create_customer_id(BODY_OBJ) },
        [STORE_ID, BODY_OBJ],
        {}
      ],
      'poll_charge' => [
        :charges, :poll_charge,
        ->(c) { c.poll_charge(CHARGE_ID, max_attempts: MAX_ATTEMPTS) },
        [STORE_ID, CHARGE_ID],
        { max_attempts: MAX_ATTEMPTS }
      ]
    }
  end

  def test_covers_every_shortcut_exactly_once
    # Keyed by label, so a duplicated row would collapse rather than silently
    # halve another shortcut's coverage.
    assert_equal 50, shortcuts.length
  end

  # -- The delegation: ids taken from the token -------------------------------

  def test_delegates_with_the_ids_from_the_token
    shortcuts.each do |label, (accessor, method, call, args, kwargs)|
      client = client_with(store_token)
      calls = watching(client, accessor, method)

      result = call.call(client)

      assert_equal 1, calls.length, "#{label} did not delegate exactly once"
      assert_equal args, calls[0][:args], "#{label} forwarded the wrong positional args"
      assert_equal kwargs, calls[0][:kwargs], "#{label} forwarded the wrong keyword args"
      # Returned untouched: anything else and the shortcut would be a second,
      # subtly different way to perform the same operation.
      assert_same RESPONSE, result, "#{label} did not return the response untouched"
    end
  end

  def test_delegates_through_the_clients_own_controller
    shortcuts.each do |label, (accessor, method, call, _args, _kwargs)|
      client = client_with(store_token)
      calls = watching(client, accessor, method)

      call.call(client)

      # Not merely "some controller": the shortcut must not quietly build a
      # second one alongside the one the accessor hands callers.
      assert_same client.public_send(accessor), calls[0][:receiver],
                  "#{label} used a different controller"
    end
  end

  # -- The guard: no usable store_id ------------------------------------------

  def test_rejects_a_token_with_no_usable_store
    # Both tokens carry a merchant, so every shortcut -- including the two-guard
    # one -- reaches the *store* guard.
    tokens = [merchant_token, jwt('merchant_id' => MERCHANT_ID, 'store_id' => 'store-1')]

    tokens.each do |token|
      shortcuts.each do |label, (accessor, method, call, _args, _kwargs)|
        client = client_with(token)
        calls = watching(client, accessor, method)

        error = assert_raises(RuntimeError, "#{label} did not raise") { call.call(client) }

        assert_includes error.message, 'store-level App Token'
        # The guard builds every message from the caller's own signature, so a
        # shortcut that forgot to identify itself would leave the user guessing
        # which of fifty calls failed.
        assert_includes error.message, label
        assert_includes error.message, 'with an explicit store id'
        # The guard runs before the controller is even reached, so a missing id
        # can never be interpolated into /stores//... .
        assert_empty calls, "#{label} built a request anyway"
      end
    end
  end

  def test_rejects_a_token_with_no_usable_ids_at_all
    # No merchant either. list_subscription_charges checks the merchant first,
    # so for that one row this surfaces the merchant message rather than the
    # store one -- both are correct, and both must still fail before a request
    # is built.
    ['not.a-jwt', nil].each do |token|
      shortcuts.each do |label, (accessor, method, call, _args, _kwargs)|
        client = client_with(token)
        calls = watching(client, accessor, method)

        error = assert_raises(RuntimeError, "#{label} did not raise") { call.call(client) }

        assert_includes error.message, 'App Token'
        assert_empty calls, "#{label} built a request anyway"
      end
    end
  end

  def test_never_puts_the_credential_in_the_message
    shortcuts.each do |label, (accessor, method, call, _args, _kwargs)|
      client = client_with(merchant_token)
      watching(client, accessor, method)

      error = assert_raises(RuntimeError) { call.call(client) }

      # The credential and its claims must never reach an error message or a log
      # -- checked on every shortcut, not a sampled one, because each is a
      # separate call site that could have composed its own message.
      refute_includes error.message, merchant_token, "#{label} leaked the token"
      refute_includes error.message, MERCHANT_ID, "#{label} leaked the merchant id"
      refute_includes error.message, STORE_ID, "#{label} leaked the store id"
    end
  end

  # -- The one shortcut scoped by merchant and store --------------------------

  def test_list_subscription_charges_rejects_a_token_with_no_merchant
    client = client_with(store_only_token)
    calls = watching(client, :subscriptions, :list_subscription_charges)

    error = assert_raises(RuntimeError) do
      client.list_subscription_charges(SUBSCRIPTION_ID)
    end

    assert_includes error.message, 'merchant'
    assert_empty calls, 'built a request without a merchant id'
    refute_includes error.message, store_only_token
    refute_includes error.message, MERCHANT_ID
    refute_includes error.message, STORE_ID
  end

  def test_list_subscription_charges_is_the_only_two_guard_shortcut
    # If another shortcut ever starts expecting a merchant id, it needs the
    # merchant-guard case above too -- this keeps that honest.
    with_merchant = shortcuts.select { |_label, row| row[3][0] == MERCHANT_ID }.keys

    assert_equal ['list_subscription_charges'], with_merchant
  end
end
