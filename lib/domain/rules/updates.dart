/// When the updater looks for a release on its own. Which release, its
/// signature and its file are `app_self_update`'s. Pure and tested.
library;

/// How often Tilawa looks for a release on its own.
const updateCheckEvery = Duration(hours: 24);

/// Whether the automatic check is due: never checked, or [updateCheckEvery]
/// has passed since [lastCheckMs] (milliseconds since the epoch). A last
/// check in the future means the clock was wrong then: due, or checks would
/// stop until that date.
bool updateCheckDue(DateTime now, int lastCheckMs) {
  if (lastCheckMs <= 0) return true;
  final since = now.difference(
    DateTime.fromMillisecondsSinceEpoch(lastCheckMs),
  );
  return since.isNegative || since >= updateCheckEvery;
}
