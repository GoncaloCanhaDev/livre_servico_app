import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/models/names.dart';
import 'package:livre_servico_app/models/person.dart';
import 'package:livre_servico_app/models/opening_list.dart';
import 'package:livre_servico_app/services/daily_tasks_service.dart';
import 'package:livre_servico_app/services/person_service.dart';
import 'package:livre_servico_app/services/sync_meta.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  testWidgets('a task is marked done by Alguém, with no such person saved', (
    tester,
  ) async {
    await pumpApp(tester, const LivreServicoApp());
    final ana = Person()
      ..fullName = 'Ana Silva'
      ..createdAt = DateTime(2026);
    SyncMeta.stamp(ana);
    await dbCall(tester, () => PersonService.instance.save(ana));
    await tapAndSettle(tester, find.text('Tarefas'));
    await tapAndSettle(tester, find.byTooltip('Feita').first);

    expect(find.text(someoneName), findsOneWidget);
    await tapAndSettle(tester, find.text(someoneName));
    await tapAndSettle(tester, find.text('Confirmar (1)'));

    final t = await dbCall(
      tester,
      () => DailyTasksService.instance.find(currentServiceDay()),
    );
    expect(jsonEncode(t!.toJson()), contains('["$someoneName"]'));
    final people = await dbCall(tester, () => PersonService.instance.all());
    expect(people.map((p) => p.fullName), ['Ana Silva']);
  });
}
