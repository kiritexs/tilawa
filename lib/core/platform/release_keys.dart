/// The public keys (base64 Ed25519) whose signatures Tilawa trusts on a
/// release: a main key and a backup. The private halves never leave the
/// owner's computers (documents/setup.md, "Signing a release").
///
/// Empty until the owner makes the keys: with no valid key, the updater
/// trusts nothing and offers no update.
const releasePublicKeys = <String>[];

/// Extra keys for a test build, comma-separated, from
/// `--dart-define=TILAWA_UPDATE_TEST_KEYS=...`; empty in a release build.
const _testKeys = String.fromEnvironment('TILAWA_UPDATE_TEST_KEYS');

/// Every key this build trusts.
List<String> trustedReleaseKeys() => [
  ...releasePublicKeys,
  for (final k in _testKeys.split(',')) ?(k.trim().isEmpty ? null : k.trim()),
];
