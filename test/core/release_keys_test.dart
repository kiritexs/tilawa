import 'dart:convert';

import 'package:app_self_update/app_self_update.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tilawa/core/platform/release_keys.dart';

/// A release build trusts the owner's main and backup keys, and nothing
/// else: with no valid key, no update could ever install.
void main() {
  test('two distinct Ed25519 public keys', () {
    expect(releasePublicKeys, hasLength(2));
    expect(releasePublicKeys.toSet(), hasLength(2));
    for (final key in releasePublicKeys) {
      expect(base64.decode(key), hasLength(32), reason: key);
    }
  });

  test('the package accepts each key on its own', () {
    for (final key in releasePublicKeys) {
      expect(
        () => Ed25519Verifier.forApp('tilawa', publicKeys: [key]),
        returnsNormally,
        reason: key,
      );
    }
  });

  test('a normal build trusts only those keys', () {
    expect(trustedReleaseKeys(), releasePublicKeys);
  });
}
