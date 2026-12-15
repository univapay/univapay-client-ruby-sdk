# univapay_client_sdk
#
# This file was automatically generated for Univapay
# by APIMATIC v3.0 ( https://www.apimatic.io ).

module UnivapayClientSdk
  # 3D-Secure authentication type. `provided` is set automatically by the server
  # when external MPI authentication data (`authentication_value`, `eci`, etc.)
  # is submitted on the request and cannot be set manually. When omitted,
  # `normal` is applied, which follows the store's 3-D Secure settings.
  class ChargeCreateRequestThreeDsMode
    CHARGE_CREATE_REQUEST_THREE_DS_MODE = [
      # TODO: Write general description for NORMAL
      NORMAL = 'normal'.freeze,

      # TODO: Write general description for REQUIRE
      REQUIRE = 'require'.freeze,

      # TODO: Write general description for FORCE
      FORCE = 'force'.freeze,

      # TODO: Write general description for PROVIDED
      PROVIDED = 'provided'.freeze
    ].freeze

    def self.validate(value)
      return false if value.nil?

      CHARGE_CREATE_REQUEST_THREE_DS_MODE.include?(value)
    end

    def self.from_value(value, default_value = NORMAL)
      return default_value if value.nil?

      str = value.to_s.strip

      case str.downcase
      when 'normal' then NORMAL
      when 'require' then REQUIRE
      when 'force' then FORCE
      when 'provided' then PROVIDED
      else
        default_value
      end
    end
  end
end
