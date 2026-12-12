import 'fold_text.dart';
import 'historico_search.dart';
import 'info_entry.dart';

/// Informações → Fornecedores: each supplier is an [InfoEntry] in this
/// bucket, its name in `title`, its code in `code` and an optional note in
/// `description`.
const fornecedoresBucket = 'fornecedores';

bool isFornecedor(InfoEntry e) => e.bucket == fornecedoresBucket;

/// The fornecedores among [entries], by name (accents and case ignored).
List<InfoEntry> fornecedoresOf(Iterable<InfoEntry> entries) =>
    [
      for (final e in entries)
        if (isFornecedor(e)) e,
    ]..sort((a, b) {
      final byName = foldText(a.title).compareTo(foldText(b.title));
      return byName != 0 ? byName : (a.code ?? '').compareTo(b.code ?? '');
    });

/// Whether [e] matches [query] by name, code or note.
bool fornecedorMatches(InfoEntry e, String query) =>
    matchesQuery('${e.title} ${e.code ?? ''} ${e.description}', query);

/// The fornecedor among [entries], other than [except], that already has
/// [code] (spaces and case ignored), or null.
InfoEntry? fornecedorWithCode(
  Iterable<InfoEntry> entries,
  String code, {
  InfoEntry? except,
}) {
  final wanted = _normCode(code);
  if (wanted.isEmpty) return null;
  for (final e in entries) {
    if (!isFornecedor(e) || identical(e, except)) continue;
    if (except != null &&
        except.syncUuid.isNotEmpty &&
        e.syncUuid == except.syncUuid) {
      continue;
    }
    if (_normCode(e.code ?? '') == wanted) return e;
  }
  return null;
}

String _normCode(String code) =>
    code.replaceAll(RegExp(r'\s+'), '').toLowerCase();

/// "🏭 Lacticínios do Vale · 104233", then the note: for WhatsApp.
String fornecedorShareText(InfoEntry e) => [
  '🏭 ${e.title} · ${e.code ?? ''}',
  if (e.description.trim().isNotEmpty) e.description.trim(),
].join('\n');

/// The whole list for WhatsApp, one "name · code" a line.
String fornecedoresShareText(List<InfoEntry> fornecedores) => [
  '🏭 Fornecedores',
  for (final e in fornecedores) '${e.title} · ${e.code ?? ''}',
].join('\n');
