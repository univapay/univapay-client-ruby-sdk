# Custom test (not auto-generated): pins get_charge(charge_id) -- the
# store-scoped convenience call that reads the store id from the configured App
# Token instead of making the caller pass (and persist) one.
#
# Two things are guarded here.
#
# First the *guard*: when the configured token carries no usable store_id, the
# call must fail before a request is built. Interpolating a missing id would
# send GET /stores//charges/{id} -- a confusing 4xx instead of a clear
# client-side failure -- so the failure cases assert not just the raise but that
# the controller was never reached.
#
# Second the *delegation*: on the happy path this must behave exactly like
# charges.get_charge(store_id, charge_id, polling:), forwarding every argument
# and returning the response untouched. Anything else and the shortcut would be
# a second, subtly different way to fetch a charge.
#
# Everything here is synthetic and offline -- no network, no environment, no
# real credential. Note the SDK test harness injects JWT_TOKEN=test-jwt, which
# is not a JWT at all, so a test resting on an env-built client would silently
# exercise only the failure path. Hence the locally built clients.
#
# Seven SDKs are expected to share this contract; keep the case table aligned
# when porting.

require 'base64'
require 'json'
require 'minitest/autorun'
require 'univapay_client_sdk'

class ClientGetChargeTest < Minitest::Test
  include UnivapayClientSdk

  MERCHANT_ID = '11ec8e24-0ecf-2c5a-923c-331b915dc311'.freeze
  STORE_ID = '11ec8e24-b133-6c68-b54d-971717202e9b'.freeze
  CHARGE_ID = '11ec8e24-c5f5-6f2e-b9b0-1f4d3c6a9e10'.freeze
  RESPONSE = Object.new

  # Builds a JWT carrying claims. Header and signature are inert -- nothing
  # verifies them.
  def jwt(claims)
    segment = lambda do |payload|
      Base64.urlsafe_encode64(JSON.generate(payload), padding: false)
    end
    "#{segment.call({ 'alg' => 'HS256', 'typ' => 'JWT' })}.#{segment.call(claims)}.c2ln"
  end

  def store_token
    jwt('merchant_id' => MERCHANT_ID, 'store_id' => STORE_ID)
  end

  def merchant_token
    jwt('merchant_id' => MERCHANT_ID)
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
  def watching(client)
    calls = []
    controller = client.charges
    controller.define_singleton_method(:get_charge) do |store_id, id, polling: nil|
      calls << { store_id: store_id, id: id, polling: polling, receiver: self }
      RESPONSE
    end
    calls
  end

  # ── The guard: no usable store_id ─────────────────────────────────────────

  def assert_guard_trips(jwt_token)
    client = client_with(jwt_token)
    calls = watching(client)

    assert_nil client.get_current_store_id, 'precondition: no store id in this token'

    error = assert_raises(RuntimeError) { client.get_charge(CHARGE_ID) }
    assert_includes error.message, 'store-level App Token'
    assert_empty calls, 'no request may be built when the store id is missing'
  end

  def test_merchant_level_token_raises
    assert_guard_trips(merchant_token)
  end

  def test_no_credentials_raises
    assert_guard_trips(nil)
  end

  def test_malformed_token_raises
    assert_guard_trips('not.a-jwt')
  end

  def test_non_uuid_store_id_raises
    assert_guard_trips(jwt('merchant_id' => MERCHANT_ID, 'store_id' => 'store-1'))
  end

  def test_never_puts_the_credential_in_the_message
    error = assert_raises(RuntimeError) { client_with(merchant_token).get_charge(CHARGE_ID) }

    assert_includes error.message, 'get_charge(store_id, charge_id)'
    refute_includes error.message, merchant_token
    refute_includes error.message, MERCHANT_ID
    refute_includes error.message, STORE_ID
  end

  # ── The delegation: store id taken from the token ─────────────────────────

  def test_delegates_with_the_store_id_from_the_token
    client = client_with(store_token)
    calls = watching(client)

    client.get_charge(CHARGE_ID)

    assert_equal 1, calls.length
    assert_equal STORE_ID, calls[0][:store_id]
    assert_equal CHARGE_ID, calls[0][:id]
    assert_nil calls[0][:polling]
  end

  def test_forwards_the_polling_flag
    client = client_with(store_token)
    calls = watching(client)

    client.get_charge(CHARGE_ID, polling: true)

    assert_equal true, calls[0][:polling]
  end

  def test_returns_the_controller_response_untouched
    client = client_with(store_token)
    watching(client)

    assert_same RESPONSE, client.get_charge(CHARGE_ID)
  end

  def test_reuses_one_controller_across_calls
    client = client_with(store_token)
    calls = watching(client)

    client.get_charge(CHARGE_ID)
    client.get_charge(CHARGE_ID)

    assert_same calls[0][:receiver], calls[1][:receiver]
  end
end
