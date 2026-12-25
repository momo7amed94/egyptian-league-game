/// The app's clock, in one place.
///
/// Tests freeze it, so a frame captured today is byte-identical to the same
/// frame captured tomorrow: nothing on screen depends on the wall clock unless
/// the running app asks for it.
DateTime? _fixed;

/// The current time. The running app gets the real clock; a test that froze
/// time gets the frozen instant.
DateTime appNow() => _fixed ?? DateTime.now();

/// Freezes the clock for a test. Pass null to hand time back to the system.
void freezeClock(DateTime? at) => _fixed = at;
