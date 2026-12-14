import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/services/etiqueta_service.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  testWidgets('labels are added by code, summed per code and marked done', (
    tester,
  ) async {
    // A computer: no camera, so Adicionar goes straight to the form.
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await pumpApp(tester, const LivreServicoApp());
      await tapAndSettle(tester, find.text('Etiquetas'));
      expect(find.textContaining('Nenhuma etiqueta por fazer'), findsOneWidget);

      Future<void> add(String code, {int morePromo = 0}) async {
        await tapAndSettle(tester, find.text('Adicionar'));
        await tester.enterText(
          find.widgetWithText(TextField, 'Código do artigo'),
          code,
        );
        for (var i = 0; i < morePromo; i++) {
          await tapAndSettle(tester, find.byTooltip('Mais Promoção'));
        }
        await tapAndSettle(tester, find.text('Guardar'));
      }

      // Nothing to make: refused.
      await tapAndSettle(tester, find.text('Adicionar'));
      await tapAndSettle(tester, find.text('Guardar'));
      expect(find.text('Leia ou escreva o código.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Cancelar'));

      await add('560 1234 567890', morePromo: 2);
      await add('5601234567890');
      var toDo = await dbCall(tester, EtiquetaService.instance.toDo);
      expect(
        [for (final e in toDo) (e.code, e.normalCount, e.promoCount)],
        [('5601234567890', 2, 2)],
      );
      expect(find.text('5601234567890'), findsOneWidget);

      await tapAndSettle(tester, find.byTooltip('Feita'));
      toDo = await dbCall(tester, EtiquetaService.instance.toDo);
      expect(toDo, isEmpty);
      final done = await dbCall(tester, EtiquetaService.instance.done);
      expect(done.single.isDone, isTrue);

      await tapAndSettle(tester, find.text('Feitas'));
      expect(find.text('5601234567890'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
