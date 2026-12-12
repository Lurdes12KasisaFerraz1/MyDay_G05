/// Endereço de um perfil, que vai dentro do código QR: `myday://perfil/<id>`.
class ProfileLink {
  ProfileLink._();

  static const String _prefix = 'myday://perfil/';

  static String forUser(int userId) => '$_prefix$userId';

  /// O id da pessoa num código lido pela câmara, ou null se o código não for
  /// de um perfil do MyDay.
  static int? userIdFrom(String? text) {
    if (text == null || !text.startsWith(_prefix)) return null;
    final id = int.tryParse(text.substring(_prefix.length));
    if (id == null || id <= 0) return null;
    return id;
  }
}
