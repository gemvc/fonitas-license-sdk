enum Status {
  ok(0, 'fonitas: ok'),
  invalidArg(-1, 'fonitas: invalid argument'),
  cryptoFail(-2, 'fonitas: cryptographic verification failed'),
  expired(-3, 'fonitas: lease expired'),
  clockRollback(-4, 'fonitas: clock rollback detected'),
  machineMismatch(-5, 'fonitas: machine fingerprint mismatch'),
  network(-6, 'fonitas: network error'),
  storage(-7, 'fonitas: secure storage error'),
  internalPanic(-99, 'fonitas: internal panic');

  const Status(this.code, this.message);
  final int code;
  final String message;

  static Status fromCode(int code) {
    for (final status in Status.values) {
      if (status.code == code) return status;
    }
    return Status.internalPanic;
  }
}

enum Tier {
  none(0),
  lite(1),
  pro(2),
  premium(3),
  ultra(4);

  const Tier(this.code);
  final int code;

  static Tier fromCode(int code) {
    for (final tier in Tier.values) {
      if (tier.code == code) return tier;
    }
    return Tier.none;
  }
}

class FonitasException implements Exception {
  FonitasException(this.status);
  final Status status;

  @override
  String toString() => status.message;
}
