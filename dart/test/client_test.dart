import 'dart:io';

import 'package:fonitas/fonitas.dart';

void main() {
  var failed = 0;
  void check(bool ok, String message) {
    if (ok) {
      stdout.writeln('ok  $message');
    } else {
      failed += 1;
      stderr.writeln('FAIL $message');
    }
  }

  check(
    FonitasException(Status.expired).toString() == 'fonitas: lease expired',
    'expired status message',
  );
  check(Tier.fromCode(99) == Tier.none, 'unknown tier fails closed');

  final lib = Platform.environment['FONITAS_CORE_LIB'] ??
      '../../fonitas-license-core/target/debug/libfonitas_core.dylib';
  final client = FonitasClient(lib);

  check(!client.isValid(), 'invalid before init');
  check(!client.hasFeature('ssh_sync'), 'feature denied before init');
  check(client.getTier() == Tier.none, 'tier none before init');

  try {
    client.init('', '');
    check(false, 'empty slug should throw');
  } on FonitasException catch (ex) {
    check(ex.status == Status.invalidArg, 'empty slug is invalid arg');
  }

  client.init('fonitas_sdk_dart_test', '');
  check(!client.isValid(), 'invalid without a lease');
  check(client.getTier() == Tier.none, 'tier none without a lease');
  check(!client.hasFeature('pro_export'), 'feature denied without a lease');

  try {
    client.activate('');
    check(false, 'empty license code should throw');
  } on FonitasException catch (ex) {
    check(ex.status == Status.invalidArg, 'empty license code is invalid arg');
  }

  client.deactivate();
  check(true, 'deactivate without a lease');

  if (failed != 0) {
    exit(1);
  }
}
