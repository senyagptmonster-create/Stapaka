/// Result of an import attempt. Import never throws at the UI layer — a bad
/// payload comes back as a message the player can read.
class ImportOutcome {
  const ImportOutcome.success(this.message) : ok = true;
  const ImportOutcome.failure(this.message) : ok = false;

  final bool ok;
  final String message;
}
