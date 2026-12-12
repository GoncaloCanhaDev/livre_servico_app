import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../models/auto2_entry.dart';
import '../../models/opening_list.dart';
import '../../models/visual_list.dart';
import '../../services/auto2_service.dart';
import '../../services/settings_service.dart';
import '../../services/whatsapp_service.dart';
import '../../theme.dart';
import '../widgets/person_picker.dart';

/// What is typed for each item: the artigos on its list, of those how many
/// were left for later and how many were out of stock, and the acertos de
/// stock in euros, as quebra and benefício (asked once "Houve acertos de
/// stock?" is answered Sim).
enum _Count {
  total(''),
  porTratar(':porTratar'),
  semStock(':semStock'),
  quebra(':acertosQuebra', euros: true),
  beneficio(':acertosBeneficio', euros: true);

  const _Count(this.draftSuffix, {this.euros = false});
  final String draftSuffix;

  /// Typed in euros (with cents), read through [parseEurosToCents].
  final bool euros;
}

/// Listas 2.0 → Automáticas, like 1.0's: each item is sent on its own once
/// done (who did it, then WhatsApp), saved to Histórico, and its fields
/// clear for the next one. The items are listed with what was typed; tapping
/// one opens a sheet with its counts and its send button. Every count not
/// yet sent is kept as a draft ([SettingsService.draft]) until it is.
class Automaticas2Tab extends StatefulWidget {
  const Automaticas2Tab({super.key});

  @override
  State<Automaticas2Tab> createState() => _Automaticas2TabState();
}

class _Automaticas2TabState extends State<Automaticas2Tab> {
  final _ctrls = {
    for (final i in Auto2Item.values)
      for (final c in _Count.values)
        (i, c): TextEditingController(
          text: SettingsService.instance.draft(_key(i, c)),
        ),
  };
  static String _key(Auto2Item i, _Count c) =>
      'auto2:${i.name}${c.draftSuffix}';

  /// "Houve acertos de stock?" for each item: null until answered.
  final _houveAcertos = {
    for (final i in Auto2Item.values)
      i: switch (SettingsService.instance.draft(_houveKey(i))) {
        'sim' => true,
        'nao' => false,
        _ => null,
      },
  };
  static String _houveKey(Auto2Item i) => 'auto2:${i.name}:houveAcertos';

  void _changed(Auto2Item i, _Count c) {
    SettingsService.instance.setDraft(_key(i, c), _ctrls[(i, c)]!.text);
    setState(() {});
  }

  void _answerAcertos(Auto2Item i, bool? houve) {
    _houveAcertos[i] = houve;
    SettingsService.instance.setDraft(_houveKey(i), switch (houve) {
      true => 'sim',
      false => 'nao',
      null => '',
    });
    setState(() {});
  }

  /// The acertos de stock's quebra and benefício to save, in cents: 0
  /// unless answered Sim.
  int _cents(Auto2Item i, _Count c) =>
      _houveAcertos[i] == true ? parseEurosToCents(_ctrls[(i, c)]!.text) : 0;

  @override
  void dispose() {
    for (final c in _ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// A count typed for [i] (never one of the [_Count.euros] fields).
  int _get(Auto2Item i, [_Count c = _Count.total]) =>
      int.tryParse(_ctrls[(i, c)]!.text) ?? 0;

  int get _total => Auto2Item.values.fold(0, (sum, i) => sum + _get(i));

  /// Why [i] can't be sent yet, or null when it can.
  String? _problem(Auto2Item i) {
    final total = _get(i);
    if (total == 0) return null;
    if (_get(i, _Count.porTratar) > total) {
      return 'Por tratar não pode ser mais do que os artigos na lista.';
    }
    if (_get(i, _Count.semStock) > total) {
      return 'Sem stock não pode ser mais do que os artigos na lista.';
    }
    return null;
  }

  /// What is still to answer for [i] before it can be sent, or null.
  String? _missing(Auto2Item i) {
    if (_get(i) == 0) return null;
    return switch (_houveAcertos[i]) {
      null => 'Falta responder se houve acertos de stock.',
      true
          when _cents(i, _Count.quebra) == 0 &&
              _cents(i, _Count.beneficio) == 0 =>
        'Escreve o valor da quebra ou do benefício (pelo menos um).',
      _ => null,
    };
  }

  bool _canSend(Auto2Item i) =>
      _get(i) > 0 && _problem(i) == null && _missing(i) == null;

  /// "2 por tratar · 1 sem stock · acertos: quebra 2,50 €" as typed for
  /// [i], or ''.
  String _extras(Auto2Item i) {
    final quebra = _cents(i, _Count.quebra);
    final beneficio = _cents(i, _Count.beneficio);
    return [
      if (_get(i, _Count.porTratar) > 0)
        '${_get(i, _Count.porTratar)} por tratar',
      if (_get(i, _Count.semStock) > 0) '${_get(i, _Count.semStock)} sem stock',
      if (quebra > 0 || beneficio > 0)
        'acertos: ${auto2AcertosText(quebra, beneficio)}',
    ].join(' · ');
  }

  Future<void> _send(Auto2Item item) async {
    if (!_canSend(item)) return;
    final value = _get(item);
    final porTratar = _get(item, _Count.porTratar);
    final semStock = _get(item, _Count.semStock);
    final houveAcertos = _houveAcertos[item];
    final quebraCents = _cents(item, _Count.quebra);
    final beneficioCents = _cents(item, _Count.beneficio);
    final today = currentServiceDay();
    final result = await pickPeopleAndDay(
      context,
      title: 'Quem fez ${item.label}?',
      subtitle:
          'Automáticas · ${item.label}: '
          '${auto2Summary(value, porTratar, semStock, quebraCents: quebraCents, beneficioCents: beneficioCents)}',
      initialDay: today,
    );
    if (result == null || !mounted) return;
    final names = result.people.map((p) => p.fullName).toList();
    final day = DateTime(result.day.year, result.day.month, result.day.day, 5);
    final isToday = day.isAtSameMomentAs(today);
    await Auto2Service.instance.send(
      item: item,
      value: value,
      porTratar: porTratar,
      semStock: semStock,
      houveAcertos: houveAcertos,
      quebraCents: quebraCents,
      beneficioCents: beneficioCents,
      names: names,
      serviceDay: isToday ? null : day,
    );
    if (!mounted) return;

    final dayNote = isToday
        ? ''
        : ' (${DateFormat("d 'de' MMMM", 'pt_PT').format(day)})';
    await WhatsAppService.sendWithConfirm(
      context,
      auto2Message(
        label: item.label,
        value: value,
        porTratar: porTratar,
        semStock: semStock,
        houveAcertos: houveAcertos,
        quebraCents: quebraCents,
        beneficioCents: beneficioCents,
        byNames: joinNames(names),
        dayNote: dayNote,
      ),
    );
    if (!mounted) return;
    setState(() {
      for (final c in _Count.values) {
        _ctrls[(item, c)]!.clear();
      }
    });
    _answerAcertos(item, null);
    for (final c in _Count.values) {
      await SettingsService.instance.setDraft(_key(item, c), '');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${item.label} guardado.')));
  }

  /// The sheet with [item]'s counts; Enviar closes it and sends.
  Future<void> _open(Auto2Item item) async {
    final send = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, setSheet) {
          void changed(_Count c) {
            _changed(item, c);
            setSheet(() {});
          }

          final problem = _problem(item);
          final missing = _missing(item);
          return Padding(
            // Above the keyboard.
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              16 + MediaQuery.viewInsetsOf(sheet).bottom,
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _field(
                    item,
                    'Artigos na lista',
                    _Count.total,
                    autofocus: true,
                    onChanged: changed,
                  ),
                  _field(
                    item,
                    'Por tratar',
                    _Count.porTratar,
                    hint: 'Ficaram para depois',
                    onChanged: changed,
                  ),
                  _field(
                    item,
                    'Sem stock',
                    _Count.semStock,
                    onChanged: changed,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Houve acertos de stock?',
                            style: TextStyle(fontSize: 15),
                          ),
                        ),
                        SegmentedButton<bool>(
                          key: const ValueKey('auto2:houveAcertos'),
                          segments: const [
                            ButtonSegment(value: false, label: Text('Não')),
                            ButtonSegment(value: true, label: Text('Sim')),
                          ],
                          selected: {?_houveAcertos[item]},
                          emptySelectionAllowed: true,
                          showSelectedIcon: false,
                          onSelectionChanged: (s) {
                            _answerAcertos(item, s.firstOrNull);
                            setSheet(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  if (_houveAcertos[item] == true) ...[
                    _field(
                      item,
                      'Quebra (€)',
                      _Count.quebra,
                      hint: 'Stock que faltava',
                      onChanged: changed,
                    ),
                    _field(
                      item,
                      'Benefício (€)',
                      _Count.beneficio,
                      hint: 'Stock que sobrava',
                      onChanged: changed,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total (benefício − quebra)',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          Text(
                            '${formatSignedCents(_cents(item, _Count.beneficio) - _cents(item, _Count.quebra))} €',
                            key: const ValueKey('auto2:acertosTotal'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (problem != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        problem,
                        style: TextStyle(color: context.colors.error),
                      ),
                    )
                  else if (missing != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        missing,
                        style: TextStyle(color: context.muted),
                      ),
                    )
                  else if (_get(item) > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Tratados: '
                        '${_get(item) - _get(item, _Count.porTratar)}'
                        ' de ${_get(item)}',
                        style: TextStyle(color: context.muted),
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    icon: const Icon(Icons.send),
                    label: Text('Enviar ${item.label}'),
                    onPressed: _canSend(item)
                        ? () => Navigator.pop(sheet, true)
                        : null,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (send == true && mounted) await _send(item);
  }

  Widget _field(
    Auto2Item item,
    String label,
    _Count c, {
    String? hint,
    bool autofocus = false,
    required void Function(_Count) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 15)),
                if (hint != null)
                  Text(
                    hint,
                    style: TextStyle(fontSize: 12, color: context.muted),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 100,
            child: TextField(
              key: ValueKey('auto2:${c.name}'),
              controller: _ctrls[(item, c)],
              autofocus: autofocus,
              textAlign: TextAlign.center,
              keyboardType: c.euros
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.number,
              inputFormatters: [
                c.euros
                    ? FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                    : FilteringTextInputFormatter.digitsOnly,
              ],
              style: TextStyle(
                fontSize: c == _Count.total ? 20 : 17,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                hintText: c.euros ? '0,00' : '0',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => onChanged(c),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Toca na secção, escreve os artigos da lista (e quantos '
              'ficaram por tratar ou sem stock), diz se houve acertos de '
              'stock (e o valor da quebra ou do benefício) e envia quando '
              'estiver feita. '
              'Os números ficam guardados até serem enviados.',
              style: TextStyle(fontSize: 12, color: context.muted),
            ),
          ),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (n, i) in Auto2Item.values.indexed) ...[
                  if (n > 0) Divider(height: 1, color: context.hairline),
                  ListTile(
                    title: Text(i.label),
                    subtitle: switch (_extras(i)) {
                      '' => null,
                      final extras => Text(extras),
                    },
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_get(i) > 0)
                          Text(
                            '${_get(i)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: context.colors.primary,
                            ),
                          ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () => _open(i),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: AppColors.black,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    '$_total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
