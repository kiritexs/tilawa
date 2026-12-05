/// When the updater looks for a release on its own. Which release, its
/// signature and its file are `app_self_update`'s. Pure and tested.
library;

/// How often Tilawa looks for a release on its own.
const updateCheckEvery = Duration(hours: 24);

/// Whether the automatic check is due: never checked, or [updateCheckEvery]
/// has passed since [lastCheckMs] (milliseconds since the epoch).
bool updateCheckDue(DateTime now, int lastCheckMs) =>
    lastCheckMs <= 0 ||
    now.difference(DateTime.fromMillisecondsSinceEpoch(lastCheckMs)) >=
        updateCheckEvery;
