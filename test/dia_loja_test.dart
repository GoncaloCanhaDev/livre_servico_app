import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/models/dia_loja.dart';
import 'package:livre_servico_app/screens/dia_loja_screen.dart';
import 'package:livre_servico_app/services/dia_loja_service.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

/// A 1×1 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  test('diaLojaTitle', () {
    final now = DateTime(2026, 12, 6, 10);
    expect(diaLojaTitle(DateTime(2026, 12, 6), now), 'Hoje');
    expect(diaLojaTitle(DateTime(2026, 12, 5), now), 'Ontem');
    expect(
      diaLojaTitle(DateTime(2026, 12, 4), now),
      'Sexta-feira, 4 de dezembro',
    );
    expect(
      diaLojaTitle(DateTime(2025, 12, 4), now),
      'Quinta-feira, 4 de dezembro 2025',
    );
  });

  test('JSON keeps every field', () {
    final d = DiaLoja()
      ..day = DateTime(2026, 12, 4)
      ..photoPaths = ['photo:a.jpg', 'photo:b.jpg']
      ..addedBy = 'Ana Silva'
      ..createdAt = DateTime(2026, 12, 4, 11, 3);
    final back = DiaLoja.fromJson(jsonDecode(jsonEncode(d.toJson())));
    expect(back.day, d.day);
    expect(back.photoPaths, d.photoPaths);
    expect(back.addedBy, 'Ana Silva');
    expect(back.createdAt, d.createdAt);
  });

  group('screen', () {
    setUp(openAppDb);
    tearDown(closeAppDb);

    testWidgets('shows the reports newest first and removes one', (
      tester,
    ) async {
      final now = DateTime.now();
      await dbCall(
        tester,
        () => DiaLojaService.instance.add(
          day: now.subtract(const Duration(days: 1)),
          photos: [_png],
          addedBy: 'Rui Costa',
        ),
      );
      await dbCall(
        tester,
        () => DiaLojaService.instance.add(day: now, photos: [_png, _png]),
      );
      await pumpApp(tester, const LivreServicoApp());
      await tapAndSettle(tester, find.text('Loja'));
      await tapAndSettle(tester, find.text('Dia da loja'));

      final hoje = tester.getTopLeft(find.text('Hoje')).dy;
      final ontem = tester.getTopLeft(find.text('Ontem')).dy;
      expect(hoje, lessThan(ontem));
      expect(find.text('Abrir · 2 imagens'), findsOneWidget);
      expect(find.textContaining('por Rui Costa'), findsOneWidget);

      // Signed out the access is full, so this device manages them.
      await tapAndSettle(tester, find.byTooltip('Remover').last);
      await tapAndSettle(tester, find.text('Remover'));
      expect(find.text('Ontem'), findsNothing);
      expect(find.text('Hoje'), findsOneWidget);

      await tapAndSettle(tester, find.text('Abrir · 2 imagens'));
      expect(find.byType(PageView), findsOneWidget);
    });
  });
}
