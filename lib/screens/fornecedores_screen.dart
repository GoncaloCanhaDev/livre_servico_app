import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/fornecedores.dart';
import '../models/info_entry.dart';
import '../services/info_service.dart';
import '../services/whatsapp_service.dart';
import '../theme.dart';
import 'widgets/wide_layout.dart';

/// Informações → Fornecedores: the store's suppliers with their codes, by
/// name, with a search by name, code or note. Tapping one offers Copiar
/// código, Partilhar, Editar and Apagar; Adicionar asks for the name, the
/// code (never one another fornecedor has) and a note.
class FornecedoresScreen extends StatefulWidget {
  const FornecedoresScreen({super.key});

  @override
  State<FornecedoresScreen> createState() => _FornecedoresScreenState();
}

class _FornecedoresScreenState extends State<FornecedoresScreen> {
  final _search = TextEditingController();
  List<InfoEntry>? _all;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final entries = fornecedoresOf(await InfoService.instance.all());
    if (mounted) setState(() => _all = entries);
  }

  Future<void> _copy(InfoEntry e) async {
    await Clipboard.setData(ClipboardData(text: e.code ?? ''));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Código de ${e.title} copiado.')));
  }

  Future<void> _edit([InfoEntry? existing]) async {
    final saved = await showDialog<InfoEntry>(
      context: context,
      builder: (_) =>
          _FornecedorDialog(existing: existing, others: _all ?? const []),
    );
    if (saved == null) return;
    await InfoService.instance.save(saved);
    await _reload();
  }

  Future<void> _delete(InfoEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar'),
        content: Text('Apagar o fornecedor "${e.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: context.colors.error),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await InfoService.instance.delete(e);
    await _reload();
  }

  Future<void> _actions(InfoEntry e) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                e.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text('Código ${e.code ?? ''}'),
            ),
            const Divider(height: 1),
            for (final (key, icon, label) in [
              ('copy', Icons.copy, 'Copiar código'),
              ('share', Icons.share, 'Partilhar'),
              ('edit', Icons.edit, 'Editar'),
              ('delete', Icons.delete_outline, 'Apagar'),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: () => Navigator.pop(sheet, key),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'copy':
        await _copy(e);
      case 'share':
        await WhatsAppService.sendWithConfirm(context, fornecedorShareText(e));
      case 'edit':
        await _edit(e);
      case 'delete':
        await _delete(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final shown = [
      for (final e in all ?? const <InfoEntry>[])
        if (fornecedorMatches(e, _search.text)) e,
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fornecedores'),
        actions: [
          if (all != null && all.isNotEmpty)
            IconButton(
              tooltip: 'Partilhar a lista',
              icon: const Icon(Icons.share),
              onPressed: () => WhatsAppService.sendWithConfirm(
                context,
                fornecedoresShareText(all),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Adicionar'),
      ),
      body: SafeArea(
        child: all == null
            ? const Center(child: CircularProgressIndicator())
            : ReadableWidth(
                child: ListView(
                  // Room for the floating button under the last one.
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    TextField(
                      controller: _search,
                      decoration: InputDecoration(
                        labelText: 'Procurar',
                        hintText: 'Nome ou código',
                        prefixIcon: const Icon(Icons.search),
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Limpar',
                                icon: const Icon(Icons.clear),
                                onPressed: () =>
                                    setState(() => _search.clear()),
                              ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      all.isEmpty
                          ? 'Ainda não há fornecedores. Toque em Adicionar '
                                'para pôr o primeiro, com o seu código.'
                          : shown.isEmpty
                          ? 'Nenhum fornecedor encontrado.'
                          : shown.length == all.length
                          ? '${all.length} '
                                '${all.length == 1 ? 'fornecedor' : 'fornecedores'}'
                          : '${shown.length} de ${all.length}',
                      style: TextStyle(color: context.muted, fontSize: 13),
                    ),
                    if (shown.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (final (n, e) in shown.indexed) ...[
                              if (n > 0)
                                Divider(height: 1, color: context.hairline),
                              _FornecedorTile(
                                entry: e,
                                onTap: () => _actions(e),
                                onCopy: () => _copy(e),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _FornecedorTile extends StatelessWidget {
  const _FornecedorTile({
    required this.entry,
    required this.onTap,
    required this.onCopy,
  });

  final InfoEntry entry;
  final VoidCallback onTap;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final note = entry.description.trim();
    return ListTile(
      title: Text(entry.title),
      subtitle: note.isEmpty ? null : Text(note),
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            entry.code ?? '',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: context.colors.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          IconButton(
            tooltip: 'Copiar código',
            icon: const Icon(Icons.copy, size: 18),
            onPressed: onCopy,
          ),
        ],
      ),
    );
  }
}

/// Adds or edits a fornecedor: pops the entry to save, or null.
class _FornecedorDialog extends StatefulWidget {
  const _FornecedorDialog({this.existing, required this.others});

  final InfoEntry? existing;

  /// Every fornecedor, to refuse a code already taken.
  final List<InfoEntry> others;

  @override
  State<_FornecedorDialog> createState() => _FornecedorDialogState();
}

class _FornecedorDialogState extends State<_FornecedorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.title);
  late final _code = TextEditingController(text: widget.existing?.code);
  late final _note = TextEditingController(text: widget.existing?.description);

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final e =
        widget.existing ??
        (InfoEntry()
          ..bucket = fornecedoresBucket
          ..createdAt = DateTime.now());
    e
      ..title = _name.text.trim()
      ..code = _code.text.trim()
      ..description = _note.text.trim();
    Navigator.pop(context, e);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Novo fornecedor' : 'Editar fornecedor',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const ValueKey('fornecedor:nome'),
                controller: _name,
                autofocus: widget.existing == null,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nome'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Escreva o nome.' : null,
              ),
              TextFormField(
                key: const ValueKey('fornecedor:codigo'),
                controller: _code,
                decoration: const InputDecoration(labelText: 'Código'),
                validator: (v) {
                  final code = (v ?? '').trim();
                  if (code.isEmpty) return 'Escreva o código.';
                  final taken = fornecedorWithCode(
                    widget.others,
                    code,
                    except: widget.existing,
                  );
                  return taken == null
                      ? null
                      : 'Já é o código de ${taken.title}.';
                },
              ),
              TextFormField(
                key: const ValueKey('fornecedor:nota'),
                controller: _note,
                minLines: 1,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Nota (opcional)',
                  hintText: 'Ex.: o que fornece, dia de entrega',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}
