# Hand-authored SDK extensions kept OUTSIDE the generated files.
#
# APIMatic regenerates the controllers and the client on every build, so any
# customization injected into those files risks a merge conflict whenever the
# spec changes nearby. Keeping the extensions here -- in a file APIMatic never
# generates -- means regeneration can never conflict with them.
#
# This file used to depend on being required LAST, from the end of
# lib/univapay_client_sdk.rb, so that the classes it reopens were already
# defined. That position is exactly where APIMatic appends the require for each
# new controller, so the two always collided — a conflict on every regeneration
# that adds an endpoint group.
#
# Instead this file now pulls in the classes it reopens, and each reopened class
# below restates its `< BaseApi` superclass. Both make it load-order
# independent, so the require can live somewhere APIMatic never edits (the
# bottom of client.rb) and the generated entry point stays pristine.

require_relative 'http/http_call_back'
# base_api resolves APIException at class-definition time, so the exception has to
# be loaded first — the generated entry point does that further down its own list,
# which is after this file now runs.
require_relative 'exceptions/api_exception'
require_relative 'apis/base_api'
# charge_status is referenced at class-definition time by CHARGE_TRANSITIONS
# below, so it cannot rely on the generated entry point's own require order.
require_relative 'models/charge_status'
require_relative 'apis/charges_api'
require_relative 'apis/cancels_api'
require_relative 'apis/refunds_api'
require_relative 'apis/subscriptions_api'

module UnivapayClientSdk
  # Injects an Idempotency-Key header into mutating requests if absent.
  class IdempotencyCallback < HttpCallBack
    def initialize(user_callback = nil)
      @user_callback = user_callback
      super()
    end

    def on_before_request(request)
      if request
        method = request.http_method.to_s.upcase
        if %w[POST PUT PATCH].include?(method)
          headers = request.headers || {}
          has_idempotency = headers.any? { |k, _| k.to_s.downcase == 'idempotency-key' }
          unless has_idempotency
            require 'securerandom'
            request.headers['Idempotency-Key'] = SecureRandom.uuid
          end
        end
      end
      @user_callback&.on_before_request(request)
    end

    def on_after_response(response)
      @user_callback&.on_after_response(response)
    end

    def method_missing(method_name, *args, &block)
      if @user_callback && @user_callback.respond_to?(method_name)
        @user_callback.send(method_name, *args, &block)
      else
        super
      end
    end

    def respond_to_missing?(method_name, include_private = false)
      (@user_callback && @user_callback.respond_to?(method_name, include_private)) || super
    end
  end

  # poll_* helpers, reopened onto the generated controller classes.
  class ChargesApi < BaseApi
    # Valid transitions out of each non-final charge status; polling stops only
    # when the charge reaches a status reachable from where it started — e.g.
    # polling an `awaiting` charge (3DS) waits for `authorized`, it does not
    # stop on `awaiting`. A charge already in a final status returns immediately;
    # on attempt exhaustion the latest response is returned (a poll timeout, not
    # a failure — fall back to the webhook).
    CHARGE_TRANSITIONS = {
      ChargeStatus::PENDING => [
        ChargeStatus::AWAITING,
        ChargeStatus::AUTHORIZED,
        ChargeStatus::SUCCESSFUL,
        ChargeStatus::FAILED,
        ChargeStatus::ERROR,
        ChargeStatus::CANCELED
      ],
      ChargeStatus::AWAITING => [
        ChargeStatus::AUTHORIZED,
        ChargeStatus::SUCCESSFUL,
        ChargeStatus::FAILED,
        ChargeStatus::ERROR,
        ChargeStatus::CANCELED
      ],
      ChargeStatus::AUTHORIZED => [
        ChargeStatus::SUCCESSFUL,
        ChargeStatus::FAILED,
        ChargeStatus::ERROR,
        ChargeStatus::CANCELED
      ]
    }.freeze

    def poll_charge(store_id, id, max_attempts: 10)
      # Instant read (no hold) to key the transition map off the charge's current
      # status; a held first read could observe a transition and re-key the map
      # one state too far.
      response = get_charge(store_id, id)
      status = response && response.data ? response.data.status : nil
      return response if !status.nil? && !CHARGE_TRANSITIONS.key?(status)

      targets = CHARGE_TRANSITIONS[status.nil? ? ChargeStatus::PENDING : status]
      attempts = 0
      while attempts < max_attempts
        response = get_charge(store_id, id, polling: true)
        if response && response.data && targets.include?(response.data.status)
          return response
        end
        attempts += 1
      end
      response
    end
  end

  class CancelsApi < BaseApi
    def poll_cancel(store_id, charge_id, id, max_attempts: 10)
      terminal_statuses = [
        CancelStatus::SUCCESSFUL,
        CancelStatus::FAILED,
        CancelStatus::ERROR
      ]
      attempts = 0
      while attempts < max_attempts
        response = get_cancel(store_id, charge_id, id, polling: true)
        if response && response.data && terminal_statuses.include?(response.data.status)
          return response
        end
        attempts += 1
      end
      get_cancel(store_id, charge_id, id, polling: true)
    end
  end

  class RefundsApi < BaseApi
    def poll_refund(store_id, charge_id, id, max_attempts: 10)
      terminal_statuses = [
        RefundStatus::SUCCESSFUL,
        RefundStatus::FAILED,
        RefundStatus::ERROR
      ]
      attempts = 0
      while attempts < max_attempts
        response = get_refund(store_id, charge_id, id, polling: true)
        if response && response.data && terminal_statuses.include?(response.data.status)
          return response
        end
        attempts += 1
      end
      get_refund(store_id, charge_id, id, polling: true)
    end
  end

  class SubscriptionsApi < BaseApi
    def poll_subscription(store_id, id, max_attempts: 10)
      attempts = 0
      while attempts < max_attempts
        response = get_subscription(store_id, id, polling: true)
        if response && response.data && response.data.status != SubscriptionStatus::UNVERIFIED
          return response
        end
        attempts += 1
      end
      get_subscription(store_id, id, polling: true)
    end
  end
  # ── App token (JWT) claim decoding ────────────────────────────────────────
  #
  # A UnivaPay app token JWT carries the context it was issued for. A
  # store-level token has both `merchant_id` and `store_id`; a merchant-level
  # token has only `merchant_id`.
  #
  # Decoding only reads the payload segment -- it does NOT verify the
  # signature, which is deliberate. The value is the caller's own credential,
  # already trusted by virtue of being configured on the client; nothing here
  # is an authorization decision. Never use these values to authenticate a
  # third party's token.
  module AppJwt
    # Matches the canonical 8-4-4-4-12 hexadecimal UUID form.
    UUID_PATTERN = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i.freeze

    # Decodes the payload segment of a JWT without verifying its signature.
    #
    # @param jwt_token [String, nil] The JWT to decode.
    # @return [Hash, nil] The decoded claims, or nil unless the token is a
    #   well-formed three-segment JWT whose payload segment is base64url-encoded
    #   JSON describing an object.
    def self.decode_payload(jwt_token)
      return nil if jwt_token.nil? || !jwt_token.is_a?(String) || jwt_token.empty?

      segments = jwt_token.split('.', -1)
      return nil unless segments.length == 3

      begin
        # unpack1('m0') is strict base64 and needs no `base64` gem, which stopped
        # being a default gem in Ruby 3.4. It requires correct padding, so
        # translate base64url to base64 and pad first.
        base64 = segments[1].tr('-_', '+/')
        base64 += '=' * ((4 - (base64.length % 4)) % 4)
        payload = JSON.parse(base64.unpack1('m0'))
      rescue ArgumentError, JSON::ParserError
        return nil
      end
      payload.is_a?(Hash) ? payload : nil
    end

    # Reads a claim from a JWT payload and returns it only if it is a UUID.
    #
    # Anything else -- claim absent, nil, not a string, or a string that is not
    # a canonical UUID -- yields nil, so a caller never has to distinguish "not
    # set" from "could not decode".
    #
    # @param jwt_token [String, nil] The JWT to decode.
    # @param claim [String] Name of the claim to read.
    # @return [String, nil] The claim value as a UUID string, or nil.
    def self.read_uuid_claim(jwt_token, claim)
      payload = decode_payload(jwt_token)
      return nil if payload.nil?

      value = payload[claim]
      value.is_a?(String) && UUID_PATTERN.match?(value) ? value : nil
    end

    # Asserts that a store id was resolvable from the configured app token.
    #
    # Named and shaped to match `AppJwt.requireStoreId` in the Java and PHP
    # SDKs, `RequireStoreId` in the C# one and `requireStoreId` in the
    # TypeScript and Python ones, so the guard reads the same in every language.
    # Returning the id (rather than fetching on the caller's behalf) keeps the
    # check ahead of every side effect.
    #
    # @param store_id [String, nil] The store id read from the token, or nil.
    # @return [String] store_id, when it is present.
    # @raise [RuntimeError] When it is not -- before any request is built, so a
    #   missing id can never reach the request path.
    def self.require_store_id(store_id, shortcut, explicit)
      return store_id unless store_id.nil?

      # Says nothing about the token itself: the credential and its claims must
      # never reach an error message or a log. A merchant-level token reaching
      # here is not a broken token -- it is simply not scoped to a store.
      raise "#{shortcut} requires a store-level App Token: the configured " \
            'token carries no usable "store_id" claim. Use a store-level App ' \
            "Token, or call #{explicit} with an explicit store id."
    end

    # Asserts that a merchant id was resolvable from the configured app token.
    #
    # The store guard's sibling, for the one shortcut whose endpoint is scoped
    # by both ids (`list_subscription_charges`). Every app token carries a
    # `merchant_id`, so unlike the store guard this is not a case callers are
    # expected to hit: it fires only for a token that could not be decoded at
    # all, and exists so that failure surfaces locally instead of as a request
    # to `/merchants//...`.
    #
    # @param merchant_id [String, nil] The merchant id read from the token.
    # @param shortcut [String] The calling shortcut's signature.
    # @param explicit [String] The explicit-ids call to fall back to.
    # @return [String] merchant_id, when it is present.
    # @raise [RuntimeError] When it is not.
    def self.require_merchant_id(merchant_id, shortcut, explicit)
      return merchant_id unless merchant_id.nil?

      # Same rule as the store guard: nothing about the token or its claims.
      raise "#{shortcut} requires an App Token carrying a merchant: the " \
            'configured token carries no usable "merchant_id" claim. Use a ' \
            "valid App Token, or call #{explicit} with an explicit merchant id."
    end
  end

  # Reopened onto the generated client class to expose the app token's context.
  class Client
    # The merchant this client's app token was issued for, decoded from the
    # configured JWT.
    #
    # Both merchant-level and store-level app tokens carry a merchant, so this
    # is set for either kind of token.
    #
    # @return [String, nil] The merchant id as a UUID string, or nil if no JWT
    #   is configured or its `merchant_id` claim is absent or not a UUID.
    def get_current_merchant_id
      AppJwt.read_uuid_claim(jwt_token_or_nil, 'merchant_id')
    end

    # The store this client's app token was issued for, decoded from the
    # configured JWT.
    #
    # Only store-level app tokens are scoped to a store. A merchant-level token
    # carries no `store_id` claim, so this returns nil for one -- use `stores`
    # to list the merchant's stores instead.
    #
    # @return [String, nil] The store id as a UUID string, or nil if no JWT is
    #   configured or its `store_id` claim is absent or not a UUID.
    def get_current_store_id
      AppJwt.read_uuid_claim(jwt_token_or_nil, 'store_id')
    end

    # Retrieves a charge without being given a store id.
    #
    # `/stores/{storeId}/charges/{id}` needs a store, which callers would
    # otherwise have to persist alongside every charge id -- but a store-level
    # app token already carries one, so this reads it from the configured token
    # and then behaves exactly like `charges.get_charge`.
    #
    # Raises before any request is built when the configured token carries no
    # `store_id` claim -- a merchant-level token, or none at all. With a
    # merchant-level token, resolve the store yourself (see `stores`) and call
    # `charges.get_charge` with it.
    #
    # @param charge_id [String] The unique identifier of the charge.
    # @param polling [Boolean, nil] If true, instructs the API to internally
    #   poll the charge status until it leaves 'pending'.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def get_charge(charge_id, polling: nil)
      # Guard first, controller second: nothing is built and no request is made
      # until a store id is known to exist.
      store_id = AppJwt.require_store_id(
        get_current_store_id,
        'get_charge(charge_id)',
        'get_charge(store_id, charge_id) on charges'
      )
      charges.get_charge(store_id, charge_id, polling: polling)
    end


    # -- Store-scoped convenience calls --------------------------------------
    #
    # Each reads the store id from the configured app token and then delegates
    # to the controller method that takes one, forwarding every remaining
    # argument unchanged. They exist so a merchant never has to persist a store
    # id alongside every charge, refund, cancel or subscription id.
    #
    # `get_charge(charge_id)` above was the first of these; these follow its
    # shape exactly. Keyword arguments stay keyword arguments, and defaults
    # mirror the controller's, so a shortcut behaves identically to the call it
    # replaces.

    # Lists a charge's refunds without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `refunds.list_refunds`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def list_refunds(charge_id, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC, metadata: nil)
      store_id = require_store(
        'list_refunds(charge_id)',
        'list_refunds(store_id, charge_id) on refunds'
      )
      refunds.list_refunds(
        store_id,
        charge_id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction,
        metadata: metadata
      )
    end

    # Refunds a charge without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `refunds.create_refund`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @param body [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def create_refund(charge_id, body, idempotency_key: nil)
      store_id = require_store(
        'create_refund(charge_id, body)',
        'create_refund(store_id, charge_id, body) on refunds'
      )
      refunds.create_refund(store_id, charge_id, body, idempotency_key: idempotency_key)
    end

    # Retrieves a refund without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `refunds.get_refund`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_refund(charge_id, id, polling: nil)
      store_id = require_store(
        'get_refund(charge_id, id)',
        'get_refund(store_id, charge_id, id) on refunds'
      )
      refunds.get_refund(store_id, charge_id, id, polling: polling)
    end

    # Updates a refund without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `refunds.update_refund`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @param id [Object] Forwarded to the controller unchanged.
    # @param body [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def update_refund(charge_id, id, body, idempotency_key: nil)
      store_id = require_store(
        'update_refund(charge_id, id, body)',
        'update_refund(store_id, charge_id, id, body) on refunds'
      )
      refunds.update_refund(
        store_id,
        charge_id,
        id,
        body,
        idempotency_key: idempotency_key
      )
    end

    # Polls a refund to a final status without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `refunds.poll_refund`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def poll_refund(charge_id, id, max_attempts: 10)
      store_id = require_store(
        'poll_refund(charge_id, id)',
        'poll_refund(store_id, charge_id, id) on refunds'
      )
      refunds.poll_refund(store_id, charge_id, id, max_attempts: max_attempts)
    end

    # Lists a charge's cancels without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `cancels.list_cancels`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def list_cancels(charge_id, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC)
      store_id = require_store(
        'list_cancels(charge_id)',
        'list_cancels(store_id, charge_id) on cancels'
      )
      cancels.list_cancels(
        store_id,
        charge_id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Cancels a charge without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `cancels.create_cancel`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def create_cancel(charge_id, idempotency_key: nil, body: nil)
      store_id = require_store(
        'create_cancel(charge_id)',
        'create_cancel(store_id, charge_id) on cancels'
      )
      cancels.create_cancel(
        store_id,
        charge_id,
        idempotency_key: idempotency_key,
        body: body
      )
    end

    # Retrieves a cancel without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `cancels.get_cancel`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_cancel(charge_id, id, polling: false)
      store_id = require_store(
        'get_cancel(charge_id, id)',
        'get_cancel(store_id, charge_id, id) on cancels'
      )
      cancels.get_cancel(store_id, charge_id, id, polling: polling)
    end

    # Updates a cancel without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `cancels.update_cancel`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @param id [Object] Forwarded to the controller unchanged.
    # @param body [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def update_cancel(charge_id, id, body, idempotency_key: nil)
      store_id = require_store(
        'update_cancel(charge_id, id, body)',
        'update_cancel(store_id, charge_id, id, body) on cancels'
      )
      cancels.update_cancel(
        store_id,
        charge_id,
        id,
        body,
        idempotency_key: idempotency_key
      )
    end

    # Polls a cancel to a final status without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `cancels.poll_cancel`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def poll_cancel(charge_id, id, max_attempts: 10)
      store_id = require_store(
        'poll_cancel(charge_id, id)',
        'poll_cancel(store_id, charge_id, id) on cancels'
      )
      cancels.poll_cancel(store_id, charge_id, id, max_attempts: max_attempts)
    end

    # Lists the store's subscriptions without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.list_store_subscriptions`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def list_store_subscriptions(search: nil, status: nil, mode: nil, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC)
      store_id = require_store(
        'list_store_subscriptions()',
        'list_store_subscriptions(store_id) on subscriptions'
      )
      subscriptions.list_store_subscriptions(
        store_id,
        search: search,
        status: status,
        mode: mode,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Simulates a subscription plan for the store without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.simulate_store_subscription_plan`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def simulate_store_subscription_plan(idempotency_key: nil, body: nil)
      store_id = require_store(
        'simulate_store_subscription_plan()',
        'simulate_store_subscription_plan(store_id) on subscriptions'
      )
      subscriptions.simulate_store_subscription_plan(
        store_id,
        idempotency_key: idempotency_key,
        body: body
      )
    end

    # Retrieves a subscription without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.get_subscription`.
    #
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_subscription(id, polling: nil)
      store_id = require_store(
        'get_subscription(id)',
        'get_subscription(store_id, id) on subscriptions'
      )
      subscriptions.get_subscription(store_id, id, polling: polling)
    end

    # Updates a subscription without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.update_subscription`.
    #
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def update_subscription(id, idempotency_key: nil, body: nil)
      store_id = require_store(
        'update_subscription(id)',
        'update_subscription(store_id, id) on subscriptions'
      )
      subscriptions.update_subscription(
        store_id,
        id,
        idempotency_key: idempotency_key,
        body: body
      )
    end

    # Cancels a subscription without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.cancel_subscription`.
    #
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def cancel_subscription(id)
      store_id = require_store(
        'cancel_subscription(id)',
        'cancel_subscription(store_id, id) on subscriptions'
      )
      subscriptions.cancel_subscription(store_id, id)
    end

    # Lists a subscription's payments without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.list_subscription_payments`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def list_subscription_payments(subscription_id, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC)
      store_id = require_store(
        'list_subscription_payments(subscription_id)',
        'list_subscription_payments(store_id, subscription_id) on subscriptions'
      )
      subscriptions.list_subscription_payments(
        store_id,
        subscription_id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Retrieves one subscription payment without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.get_subscription_payment`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @param payment_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_subscription_payment(subscription_id, payment_id)
      store_id = require_store(
        'get_subscription_payment(subscription_id, payment_id)',
        'get_subscription_payment(store_id, subscription_id, payment_id) on subscriptions'
      )
      subscriptions.get_subscription_payment(store_id, subscription_id, payment_id)
    end

    # Updates one subscription payment without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.update_subscription_payment`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @param payment_id [Object] Forwarded to the controller unchanged.
    # @param body [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def update_subscription_payment(subscription_id, payment_id, body, idempotency_key: nil)
      store_id = require_store(
        'update_subscription_payment(subscription_id, payment_id, body)',
        'update_subscription_payment(store_id, subscription_id, payment_id, body) on subscriptions'
      )
      subscriptions.update_subscription_payment(
        store_id,
        subscription_id,
        payment_id,
        body,
        idempotency_key: idempotency_key
      )
    end

    # Retrieves a subscription's latest charge without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.get_subscription_latest_charge`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_subscription_latest_charge(subscription_id)
      store_id = require_store(
        'get_subscription_latest_charge(subscription_id)',
        'get_subscription_latest_charge(store_id, subscription_id) on subscriptions'
      )
      subscriptions.get_subscription_latest_charge(store_id, subscription_id)
    end

    # Lists a subscription's charges without being given a merchant or store id.
    #
    # The one shortcut whose endpoint is scoped by both ids -- and both are in
    # the app token, so neither has to be passed. The merchant is checked first;
    # every app token carries a `merchant_id`, so that guard fires only for a
    # token that could not be decoded at all.
    #
    # @param subscription_id [String] The subscription whose charges to list.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `merchant_id` or `store_id` claim. Raised before any request is built.
    def list_subscription_charges(
      subscription_id,
      limit: 10,
      cursor: nil,
      cursor_direction: CursorDirectionQuery::DESC
    )
      shortcut = 'list_subscription_charges(subscription_id)'
      explicit = 'list_subscription_charges(merchant_id, store_id, ' \
                 'subscription_id) on subscriptions'
      # Both guards run before the controller is touched, so neither a missing
      # merchant nor a missing store can reach the request path.
      merchant_id = AppJwt.require_merchant_id(
        get_current_merchant_id, shortcut, explicit
      )
      store_id = require_store(shortcut, explicit)
      subscriptions.list_subscription_charges(
        merchant_id,
        store_id,
        subscription_id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Lists the charges for one subscription payment without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.list_charges_for_subscription_payment`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @param payment_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def list_charges_for_subscription_payment(subscription_id, payment_id, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC)
      store_id = require_store(
        'list_charges_for_subscription_payment(subscription_id, payment_id)',
        'list_charges_for_subscription_payment(store_id, subscription_id, payment_id) on subscriptions'
      )
      subscriptions.list_charges_for_subscription_payment(
        store_id,
        subscription_id,
        payment_id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Suspends a subscription without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.suspend_subscription`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def suspend_subscription(subscription_id, idempotency_key: nil, body: nil)
      store_id = require_store(
        'suspend_subscription(subscription_id)',
        'suspend_subscription(store_id, subscription_id) on subscriptions'
      )
      subscriptions.suspend_subscription(
        store_id,
        subscription_id,
        idempotency_key: idempotency_key,
        body: body
      )
    end

    # Resumes a suspended subscription without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.unsuspend_subscription`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def unsuspend_subscription(subscription_id, idempotency_key: nil)
      store_id = require_store(
        'unsuspend_subscription(subscription_id)',
        'unsuspend_subscription(store_id, subscription_id) on subscriptions'
      )
      subscriptions.unsuspend_subscription(
        store_id,
        subscription_id,
        idempotency_key: idempotency_key
      )
    end

    # Swaps the transaction token behind a subscription without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.update_subscription_token`.
    #
    # @param subscription_id [Object] Forwarded to the controller unchanged.
    # @param body [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def update_subscription_token(subscription_id, body, idempotency_key: nil)
      store_id = require_store(
        'update_subscription_token(subscription_id, body)',
        'update_subscription_token(store_id, subscription_id, body) on subscriptions'
      )
      subscriptions.update_subscription_token(
        store_id,
        subscription_id,
        body,
        idempotency_key: idempotency_key
      )
    end

    # Polls a subscription until it leaves 'unverified', without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `subscriptions.poll_subscription`.
    #
    # @param id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def poll_subscription(id, max_attempts: 10)
      store_id = require_store(
        'poll_subscription(id)',
        'poll_subscription(store_id, id) on subscriptions'
      )
      subscriptions.poll_subscription(store_id, id, max_attempts: max_attempts)
    end

    # Polls a charge out of its current status without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.poll_charge`.
    #
    # @param charge_id [Object] Forwarded to the controller unchanged.
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def poll_charge(charge_id, max_attempts: 10)
      store_id = require_store(
        'poll_charge(charge_id)',
        'poll_charge(store_id, charge_id) on charges'
      )
      charges.poll_charge(store_id, charge_id, max_attempts: max_attempts)
    end


    # Lists the store's charges without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.list_store_charges`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def list_store_charges(limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC, last_four: nil, name: nil, exp_month: nil, exp_year: nil, from: nil, to: nil, email: nil, phone: nil, amount_from: nil, amount_to: nil, currency: nil, mode: nil, metadata: nil, transaction_token_id: nil)
      store_id = require_store(
        'list_store_charges()',
        'list_store_charges(store_id) on charges'
      )
      charges.list_store_charges(
        store_id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction,
        last_four: last_four,
        name: name,
        exp_month: exp_month,
        exp_year: exp_year,
        from: from,
        to: to,
        email: email,
        phone: phone,
        amount_from: amount_from,
        amount_to: amount_to,
        currency: currency,
        mode: mode,
        metadata: metadata,
        transaction_token_id: transaction_token_id
      )
    end

    # Updates a charge without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.update_charge`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def update_charge(id, idempotency_key: nil, body: nil)
      store_id = require_store(
        'update_charge(id)',
        'update_charge(store_id, id) on charges'
      )
      charges.update_charge(store_id, id, idempotency_key: idempotency_key, body: body)
    end

    # Captures an authorized charge without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.capture_charge`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def capture_charge(id, idempotency_key: nil, body: nil)
      store_id = require_store(
        'capture_charge(id)',
        'capture_charge(store_id, id) on charges'
      )
      charges.capture_charge(store_id, id, idempotency_key: idempotency_key, body: body)
    end

    # Retrieves a charge's issuer token without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.get_charge_issuer_token`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_charge_issuer_token(id)
      store_id = require_store(
        'get_charge_issuer_token(id)',
        'get_charge_issuer_token(store_id, id) on charges'
      )
      charges.get_charge_issuer_token(store_id, id)
    end

    # Retrieves a charge's 3-D Secure issuer token without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.get_charge_three_ds_issuer_token`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_charge_three_ds_issuer_token(id)
      store_id = require_store(
        'get_charge_three_ds_issuer_token(id)',
        'get_charge_three_ds_issuer_token(store_id, id) on charges'
      )
      charges.get_charge_three_ds_issuer_token(store_id, id)
    end

    # Lists a charge's bank transfer ledgers without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.list_bank_transfer_ledgers`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def list_bank_transfer_ledgers(id)
      store_id = require_store(
        'list_bank_transfer_ledgers(id)',
        'list_bank_transfer_ledgers(store_id, id) on charges'
      )
      charges.list_bank_transfer_ledgers(store_id, id)
    end

    # Files a customs declaration for a charge without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.create_customs_declaration`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def create_customs_declaration(charge_id, body, idempotency_key: nil)
      store_id = require_store(
        'create_customs_declaration(charge_id, body)',
        'create_customs_declaration(store_id, charge_id, body) on charges'
      )
      charges.create_customs_declaration(
        store_id,
        charge_id,
        body,
        idempotency_key: idempotency_key
      )
    end

    # Retrieves a customs declaration without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.get_customs_declaration`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def get_customs_declaration(charge_id, id, polling: false)
      store_id = require_store(
        'get_customs_declaration(charge_id, id)',
        'get_customs_declaration(store_id, charge_id, id) on charges'
      )
      charges.get_customs_declaration(store_id, charge_id, id, polling: polling)
    end

    # Updates a customs declaration without being given a store id.
    #
    # The endpoint is scoped to a store, which callers would otherwise have to
    # persist -- but a store-level app token already carries one, so this reads
    # it from the configured token and then behaves exactly like
    # `charges.patch_customs_declaration`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the configured token carries no usable
    #   `store_id` claim. Raised before any request is built.
    def patch_customs_declaration(charge_id, id, body, idempotency_key: nil)
      store_id = require_store(
        'patch_customs_declaration(charge_id, id, body)',
        'patch_customs_declaration(store_id, charge_id, id, body) on charges'
      )
      charges.patch_customs_declaration(
        store_id,
        charge_id,
        id,
        body,
        idempotency_key: idempotency_key
      )
    end


    # Lists the store's transaction tokens without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_tokens.list_store_transaction_tokens`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def list_store_transaction_tokens(search: nil, customer_id: nil, type: nil, mode: nil, active: TransactionTokenActiveFilter::ACTIVE, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC)
      store_id = require_store(
        'list_store_transaction_tokens()',
        'list_store_transaction_tokens(store_id, ...) on transaction_tokens'
      )
      transaction_tokens.list_store_transaction_tokens(
        store_id,
        search: search,
        customer_id: customer_id,
        type: type,
        mode: mode,
        active: active,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Retrieves a transaction token without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_tokens.get_transaction_token`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def get_transaction_token(id, polling: nil)
      store_id = require_store(
        'get_transaction_token(id)',
        'get_transaction_token(store_id, ...) on transaction_tokens'
      )
      transaction_tokens.get_transaction_token(store_id, id, polling: polling)
    end

    # Updates a transaction token without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_tokens.update_transaction_token`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def update_transaction_token(id, idempotency_key: nil, body: nil)
      store_id = require_store(
        'update_transaction_token(id)',
        'update_transaction_token(store_id, ...) on transaction_tokens'
      )
      transaction_tokens.update_transaction_token(
        store_id,
        id,
        idempotency_key: idempotency_key,
        body: body
      )
    end

    # Deletes a transaction token without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_tokens.delete_transaction_token`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def delete_transaction_token(id)
      store_id = require_store(
        'delete_transaction_token(id)',
        'delete_transaction_token(store_id, ...) on transaction_tokens'
      )
      transaction_tokens.delete_transaction_token(store_id, id)
    end

    # Enables 3-D Secure on a transaction token without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_tokens.enable_token_three_ds`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def enable_token_three_ds(id, idempotency_key: nil, body: nil)
      store_id = require_store(
        'enable_token_three_ds(id)',
        'enable_token_three_ds(store_id, ...) on transaction_tokens'
      )
      transaction_tokens.enable_token_three_ds(
        store_id,
        id,
        idempotency_key: idempotency_key,
        body: body
      )
    end

    # Disables 3-D Secure on a transaction token without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_tokens.disable_token_three_ds`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def disable_token_three_ds(id)
      store_id = require_store(
        'disable_token_three_ds(id)',
        'disable_token_three_ds(store_id, ...) on transaction_tokens'
      )
      transaction_tokens.disable_token_three_ds(store_id, id)
    end

    # Retrieves a token's 3-D Secure issuer token without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_tokens.get_token_three_ds_issuer_token`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def get_token_three_ds_issuer_token(id)
      store_id = require_store(
        'get_token_three_ds_issuer_token(id)',
        'get_token_three_ds_issuer_token(store_id, ...) on transaction_tokens'
      )
      transaction_tokens.get_token_three_ds_issuer_token(store_id, id)
    end

    # Lists the store's webhooks without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `webhooks.list_webhooks`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def list_webhooks(limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC, active: nil)
      store_id = require_store(
        'list_webhooks()',
        'list_webhooks(store_id, ...) on webhooks'
      )
      webhooks.list_webhooks(
        store_id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction,
        active: active
      )
    end

    # Creates a webhook without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `webhooks.create_webhook`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def create_webhook(body, idempotency_key: nil)
      store_id = require_store(
        'create_webhook(body)',
        'create_webhook(store_id, ...) on webhooks'
      )
      webhooks.create_webhook(store_id, body, idempotency_key: idempotency_key)
    end

    # Retrieves a webhook without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `webhooks.get_webhook`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def get_webhook(id)
      store_id = require_store(
        'get_webhook(id)',
        'get_webhook(store_id, ...) on webhooks'
      )
      webhooks.get_webhook(store_id, id)
    end

    # Updates a webhook without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `webhooks.update_webhook`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def update_webhook(id, body, idempotency_key: nil)
      store_id = require_store(
        'update_webhook(id, body)',
        'update_webhook(store_id, ...) on webhooks'
      )
      webhooks.update_webhook(store_id, id, body, idempotency_key: idempotency_key)
    end

    # Deletes a webhook without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `webhooks.delete_webhook`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def delete_webhook(id)
      store_id = require_store(
        'delete_webhook(id)',
        'delete_webhook(store_id, ...) on webhooks'
      )
      webhooks.delete_webhook(store_id, id)
    end

    # Lists a webhook's events without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `webhooks.list_webhook_events`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def list_webhook_events(id, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC)
      store_id = require_store(
        'list_webhook_events(id)',
        'list_webhook_events(store_id, ...) on webhooks'
      )
      webhooks.list_webhook_events(
        store_id,
        id,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Lists the store's transaction history without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `transaction_history.list_store_transaction_history`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def list_store_transaction_history(mode: nil, short_id: nil, from: nil, to: nil, status: nil, type: nil, search: nil, email: nil, id: nil, metadata: nil, card_exp: nil, card_last_four: nil, cardholder: nil, card_brand: nil, brand: nil, brands: nil, currency: nil, service_provider: nil, service_providers: nil, gateway_transaction_id: nil, bank_transfer_payment_statuses: nil, bank_transfer_latest_deposit_date_from: nil, bank_transfer_latest_deposit_date_to: nil, limit: 10, cursor: nil, cursor_direction: CursorDirectionQuery::DESC)
      store_id = require_store(
        'list_store_transaction_history()',
        'list_store_transaction_history(store_id, ...) on transaction_history'
      )
      transaction_history.list_store_transaction_history(
        store_id,
        mode: mode,
        short_id: short_id,
        from: from,
        to: to,
        status: status,
        type: type,
        search: search,
        email: email,
        id: id,
        metadata: metadata,
        card_exp: card_exp,
        card_last_four: card_last_four,
        cardholder: cardholder,
        card_brand: card_brand,
        brand: brand,
        brands: brands,
        currency: currency,
        service_provider: service_provider,
        service_providers: service_providers,
        gateway_transaction_id: gateway_transaction_id,
        bank_transfer_payment_statuses: bank_transfer_payment_statuses,
        bank_transfer_latest_deposit_date_from: bank_transfer_latest_deposit_date_from,
        bank_transfer_latest_deposit_date_to: bank_transfer_latest_deposit_date_to,
        limit: limit,
        cursor: cursor,
        cursor_direction: cursor_direction
      )
    end

    # Creates a customer id for the store without being given a store id.
    #
    # Reads the store from the configured app token and then behaves exactly
    # like `stores.create_customer_id`.
    #
    # @return The controller's response, untouched.
    # @raise [RuntimeError] When the token carries no usable `store_id` claim.
    def create_customer_id(body)
      store_id = require_store(
        'create_customer_id(body)',
        'create_customer_id(store_id, ...) on stores'
      )
      stores.create_customer_id(store_id, body)
    end

    private

    # The store id this client's app token was issued for, or a raised error.
    #
    # Every shortcut above funnels through here so that the guard -- and with it
    # the rule that the credential and its claims never reach a message -- has a
    # single call site, and so each shortcut stays two readable lines.
    #
    # @param shortcut [String] This shortcut's own signature, named in the error.
    # @param explicit [String] The explicit-store call to fall back to.
    # @return [String] The store id carried by the configured app token.
    # @raise [RuntimeError] When the token carries no usable claim.
    def require_store(shortcut, explicit)
      AppJwt.require_store_id(get_current_store_id, shortcut, explicit)
    end

    # The configured JWT, or nil when no credentials are set.
    def jwt_token_or_nil
      config.bearer_auth_credentials&.jwt_token
    end
  end

end
