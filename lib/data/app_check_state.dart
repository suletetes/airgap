/// Records whether App Check activated at startup.
///
/// Cloud-capable modes are refused when attestation is unavailable so a
/// startup failure cannot silently turn into an unattested network call.
class AppCheckState {
  static bool activated = false;
}
