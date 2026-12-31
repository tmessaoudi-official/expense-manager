/// Refuses the form of an entry that was opened on something else than what is
/// there now: its old fields would take the place of the new ones without a
/// word.
final class EntryMoved implements Exception {
  const new();
}

/// The same for a form about anything else.
final class FormMoved implements Exception {
  const new();
}
