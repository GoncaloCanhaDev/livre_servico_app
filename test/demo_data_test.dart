import 'package:flutter_test/flutter_test.dart';
import 'dart:convert';

import 'package:livre_servico_app/models/aviso.dart';
import 'package:livre_servico_app/models/mapa_planograma.dart';
import 'package:livre_servico_app/models/opening_list.dart';
import 'package:livre_servico_app/models/planning.dart';
import 'package:livre_servico_app/models/teams.dart';
import 'package:livre_servico_app/services/account_service.dart';
import 'package:livre_servico_app/services/demo_data.dart';
import 'package:livre_servico_app/services/horario_service.dart';
import 'package:livre_servico_app/services/local_db.dart';
import 'package:livre_servico_app/services/mapa_planograma_service.dart';
import 'package:livre_servico_app/services/simple_pdf.dart';

import 'helpers/app_db.dart';

void main() {
  setUp(openAppDb);
  tearDown(() async {
    AccountService.instance.store = null;
    await closeAppDb();
  });

  final now = DateTime(2026, 10, 31, 11);
  LocalDb db() => LocalDb.instance;

  test('every role is there', () async {
    await seedDemo(now: now);
    final people = await db().persons.all();
    expect(people.length, greaterThanOrEqualTo(15));
    expect(people.map(roleOf).toSet(), Role.values.toSet());
    expect(people.every((p) => p.syncUuid.isNotEmpty), isTrue);
  });

  test(
    "this and next month's horário cover Livre Serviço, the visitor on it",
    () async {
      final me = await seedDemo(now: now);
      await HorarioService.instance.load();
      final months = await db().horarioMeses.all();
      expect(months.map((m) => m.month).toSet(), {
        DateTime(2026, 10),
        DateTime(2026, 11),
      });
      final month = months.first;
      final ls = (await db().persons.all()).where(
        (p) => p.team == livreServicoId,
      );
      expect(
        month.linhas.map((l) => l.personId).toSet(),
        ls.map((p) => p.syncUuid).toSet(),
      );
      final p = (await db().persons.firstWhere((p) => p.syncUuid == me))!;
      final index = HorarioService.instance.index;
      expect(index.nextDays(p, currentServiceDay(now), 7), hasLength(7));
      expect(
        index.nextDays(p, currentServiceDay(now), 7).where((d) => d.isShift),
        isNotEmpty,
      );
    },
  );

  test('the horário has changes made in the app', () async {
    await seedDemo(now: now);
    await HorarioService.instance.load();
    final people = await db().persons.all();
    final today = currentServiceDay(now);
    final index = HorarioService.instance.index;
    final joao = people.firstWhere((p) => p.fullName == 'João Pereira');
    expect(index.dayOf(joao, today)!.offLabel, 'Ausência');
    expect(index.dayOf(joao, today)!.changed, isNotNull);
    final ines = people.firstWhere((p) => p.fullName == 'Inês Rodrigues');
    final calledIn = [
      for (var i = 0; i < 7; i++)
        index.dayOf(ines, DateTime(today.year, today.month, today.day + i)),
    ].where((d) => d?.changed != null);
    expect(calledIn.single!.isShift, isTrue);
    expect(calledIn.single!.changed!.fileCode, 'FO');
  });

  test('the visitor is the Livre Serviço Chefe de Secção, dia', () async {
    final me = await seedDemo(now: now);
    final p = (await db().persons.firstWhere((p) => p.syncUuid == me))!;
    expect(
      (roleOf(p), p.team, turnoOf(p)),
      (Role.chefeSeccao, livreServicoId, Turno.dia),
    );
    final store = AccountService.instance.store!;
    expect((store.personId, store.access.level, store.pending), (me, 3, false));
  });

  test('today is alive', () async {
    await seedDemo(now: now);
    final people = await db().persons.all();
    final today = currentServiceDay(now);
    expect(people.where((p) => isBirthdayOn(p, today)), isNotEmpty);
    expect(people.where((p) => awayTagOn(p, today) != null), isNotEmpty);
    expect(
      people.where((p) => tenureTagOf(p, today) == 'Em formação'),
      isNotEmpty,
    );
    final daily = await db().dailyTasks.firstWhere(
      (t) => t.serviceDay.isAtSameMomentAs(today),
    );
    expect(daily, isNotNull);
    expect(daily!.verificacaoTemperaturas, isTrue);
    expect(daily.kiwiFecho, isFalse);
    expect(await db().truckReceptions.all(), isNotEmpty);
    expect(await db().inventories.all(), isNotEmpty);
    expect(await db().infoEntries.all(), isNotEmpty);
  });

  test('an unseen aviso waits for the visitor', () async {
    final me = await seedDemo(now: now);
    final avisos = await db().avisos.all();
    expect(
      avisosOnHome(avisos, await db().avisoVistos.all(), me, now),
      isNotEmpty,
    );
    expect(avisosSent(avisos, me, now), isNotEmpty);
  });

  test('a pedido is overdue', () async {
    await seedDemo(now: now);
    final pedidos = await db().pedidos.all();
    expect(
      pedidos.where(
        (p) =>
            p.finishedAt == null &&
            p.expectedDate != null &&
            p.expectedDate!.isBefore(now.subtract(const Duration(days: 1))),
      ),
      isNotEmpty,
    );
  });

  test('a PDF planograma over a corredor, partly done', () async {
    await seedDemo(now: now);
    final p = (await db().mapaPlanogramas.all()).single;
    final items = {for (final i in await db().mapaItems.all()) i.syncUuid};
    expect(needsReview(p, items), isFalse);
    expect(planogramaState(p), PlanogramaState.parcial);
    final pdf = await MapaPlanogramaService.instance.pdfBytes(p);
    expect(latin1.decode(pdf!), contains('/Count ${p.pageCount}'));
  });

  test('a PDF of several pages', () {
    final pdf = latin1.decode(
      simplePdfPages([
        (title: 'A', lines: const ['um']),
        (title: 'B', lines: const []),
        (title: 'C', lines: const []),
      ]),
    );
    expect(pdf, startsWith('%PDF-'));
    expect(pdf, contains('/Count 3'));
    expect('/Type /Page '.allMatches(pdf), hasLength(3));
  });
}
