# frozen_string_literal: true

require_relative "../lib/fonitas"

failed = 0
def check(ok, message)
  if ok
    puts "ok  #{message}"
    0
  else
    warn "FAIL #{message}"
    1
  end
end

failed += check(Fonitas::Error.new(Fonitas::Status[:expired]).message == "fonitas: lease expired",
                "expired status message")
failed += check(Fonitas.tier_from(99) == Fonitas::Tier[:none], "unknown tier fails closed")

lib = ENV["FONITAS_CORE_LIB"] || File.expand_path(
  "../../fonitas-license-core/target/debug/libfonitas_core.dylib", __dir__
)
client = Fonitas::Client.new(lib)
failed += check(client.valid? == false, "invalid before init")
failed += check(client.feature?("ssh_sync") == false, "feature denied before init")
failed += check(client.tier == Fonitas::Tier[:none], "tier none before init")

begin
  client.init("", "")
  failed += check(false, "empty slug should throw")
rescue Fonitas::Error => e
  failed += check(e.status == Fonitas::Status[:invalid_arg], "empty slug is invalid arg")
end

client.init("fonitas_sdk_ruby_test", "")
failed += check(client.valid? == false, "invalid without a lease")
failed += check(client.tier == Fonitas::Tier[:none], "tier none without a lease")
failed += check(client.feature?("pro_export") == false, "feature denied without a lease")

begin
  client.activate("")
  failed += check(false, "empty license code should throw")
rescue Fonitas::Error => e
  failed += check(e.status == Fonitas::Status[:invalid_arg], "empty license code is invalid arg")
end

client.deactivate
failed += check(true, "deactivate without a lease")
exit(failed.zero? ? 0 : 1)
