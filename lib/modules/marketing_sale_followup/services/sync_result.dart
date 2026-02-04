class SyncResult {
  final bool success;
  final String message;

  const SyncResult({
    required this.success,
    required this.message,
  });

  /// Helpers pratiques (optionnel mais propre)
  static const SyncResult ok = SyncResult(
    success: true,
    message: 'Synchronisation réussie',
  );

  static SyncResult fail(String msg) => SyncResult(
    success: false,
    message: msg,
  );
}
