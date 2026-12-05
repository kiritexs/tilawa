/// The public keys (base64 Ed25519) whose signatures Tilawa trusts on a
/// release: a main key and a backup. The private halves never leave the
/// owner's computers (documents/setup.md, "Signing keys"). Releases are
/// signed with the main key; the backup takes over if the main is lost.
/// Removing a key here stops trusting it only in the versions after.
const releasePublicKeys = <String>[
  // Main, 2026-12-05.
  'vxCDFaGXpENTNwWLCAGPYahQFqB3ha55+EhX5vXKI1k=',
  // Backup, 2026-12-05.
  'iWDFyab3kFJz1CjERtt7zIE/0bP1L77zDbG1Rg2oulY=',
];

/// Extra keys for a test build, comma-separated, from
/// `--dart-define=TILAWA_UPDATE_TEST_KEYS=...`; empty in a release build.
const _testKeys = String.fromEnvironment('TILAWA_UPDATE_TEST_KEYS');

/// Every key this build trusts.
List<String> trustedReleaseKeys() => [
  ...releasePublicKeys,
  for (final k in _testKeys.split(',')) ?(k.trim().isEmpty ? null : k.trim()),
];
