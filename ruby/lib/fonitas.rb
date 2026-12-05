# frozen_string_literal: true

require "fiddle"
require "fiddle/import"

module Fonitas
  Status = {
    ok: 0,
    invalid_arg: -1,
    crypto_fail: -2,
    expired: -3,
    clock_rollback: -4,
    machine_mismatch: -5,
    network: -6,
    storage: -7,
    internal_panic: -99
  }.freeze

  STATUS_MESSAGES = {
    Status[:ok] => "fonitas: ok",
    Status[:invalid_arg] => "fonitas: invalid argument",
    Status[:crypto_fail] => "fonitas: cryptographic verification failed",
    Status[:expired] => "fonitas: lease expired",
    Status[:clock_rollback] => "fonitas: clock rollback detected",
    Status[:machine_mismatch] => "fonitas: machine fingerprint mismatch",
    Status[:network] => "fonitas: network error",
    Status[:storage] => "fonitas: secure storage error",
    Status[:internal_panic] => "fonitas: internal panic"
  }.freeze

  Tier = {
    none: 0,
    lite: 1,
    pro: 2,
    premium: 3,
    ultra: 4
  }.freeze

  class Error < StandardError
    attr_reader :status

    def initialize(status)
      @status = status
      super(STATUS_MESSAGES[status] || "fonitas: status #{status}")
    end
  end

  def self.tier_from(code)
    Tier.value?(code) ? code : Tier[:none]
  end

  # Thin Fiddle wrapper. A second init replaces the process-wide native runtime.
  class Client
    def initialize(lib_path)
      @lib = Module.new do
        extend Fiddle::Importer
        dlload lib_path
        extern "int fonitas_init(char*, char*)"
        extern "int fonitas_activate(char*)"
        extern "int fonitas_refresh(void)"
        extern "unsigned char fonitas_is_valid(void)"
        extern "int fonitas_get_tier(void)"
        extern "unsigned char fonitas_has_feature(char*)"
        extern "int fonitas_sync_jwks(void)"
        extern "int fonitas_deactivate(void)"
        extern "void fonitas_free_string(void*)"
      end
    end

    def init(app_slug, storage_dir)
      check @lib.fonitas_init(app_slug, storage_dir)
    end

    def activate(license_code)
      check @lib.fonitas_activate(license_code)
    end

    def refresh
      check @lib.fonitas_refresh
    end

    def valid?
      @lib.fonitas_is_valid != 0
    end

    def tier
      Fonitas.tier_from(@lib.fonitas_get_tier)
    end

    def feature?(feature_key)
      @lib.fonitas_has_feature(feature_key) != 0
    end

    def sync_jwks
      check @lib.fonitas_sync_jwks
    end

    def deactivate
      check @lib.fonitas_deactivate
    end

    private

    def check(code)
      raise Error, code unless code == Status[:ok]
    end
  end
end
