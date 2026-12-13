import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa_planograma.dart';

MapaPlanograma _p({
  int pageCount = 7,
  int startPage = 4,
  List<(String, int)> gondolas = const [('a', 1), ('b', 2), ('c', 1)],
}) => MapaPlanograma()
  ..name = 'Bolachas'
  ..pdfRef = 'photo:x.pdf'
  ..pageCount = pageCount
  ..startPage = startPage
  ..gondolas = [
    for (final (uuid, pages) in gondolas)
      PlanogramaGondola(item: uuid, pages: pages),
  ]
  ..createdAt = DateTime(2026, 12, 12)
  ..createdBy = 'Ana';

final _at = DateTime(2026, 12, 12, 10);

void main() {
  test('each gôndola gets the next pages from the start page', () {
    final p = _p();
    expect(pagesFor(p, 'a'), [4]);
    expect(pagesFor(p, 'b'), [5, 6]);
    expect(pagesFor(p, 'c'), [7]);
    expect(pagesFor(p, 'z'), isEmpty);
    expect(assignedPages(p), 4);
  });

  test('the pages left for gôndolas, never negative', () {
    expect(availablePages(_p(pageCount: 10, startPage: 4)), 7);
    expect(availablePages(_p(pageCount: 3, startPage: 5)), 0);
    expect(pagesAssignedText(_p()), '4 de 4 páginas atribuídas');
  });

  test('a planograma needs review when its pages and gôndolas differ', () {
    final all = {'a', 'b', 'c'};
    expect(needsReview(_p(), all), isFalse);
    expect(needsReview(_p(), {'a', 'b'}), isTrue);
    expect(needsReview(_p(pageCount: 10), all), isTrue);
    expect(needsReview(_p(pageCount: 3, startPage: 5), all), isTrue);
  });

  test('tapping a gôndola again takes it out, the rest keep their order', () {
    final p = _p();
    toggleGondola(p, 'd');
    expect(p.gondolas.map((g) => g.item), ['a', 'b', 'c', 'd']);
    toggleGondola(p, 'b');
    expect(p.gondolas.map((g) => g.item), ['a', 'c', 'd']);
    expect(pagesFor(p, 'c'), [5]);
    setGondolaPages(p, 'a', 0);
    expect(p.gondolas.first.pages, 1);
    setGondolaPages(p, 'a', 2);
    expect(pagesFor(p, 'c'), [6]);
  });

  test('partly done, then done as a whole once every gôndola is', () {
    final p = _p();
    expect(planogramaState(p), PlanogramaState.porFazer);
    markGondola(p, 'a', true, ['Ana'], _at);
    markGondola(p, 'b', true, ['Rui'], _at);
    expect(planogramaState(p), PlanogramaState.parcial);
    expect(gondolasProgressText(p), '2 de 3 gôndolas');
    expect(gondolaDone(p, 'a'), isTrue);
    expect(gondolaDone(p, 'c'), isFalse);
    markGondola(p, 'b', false, const [], _at);
    expect(gondolasProgressText(p), '1 de 3 gôndolas');
    markGondola(p, 'b', true, ['Rui'], _at);
    markGondola(p, 'c', true, ['Ana'], _at);
    expect(planogramaState(p), PlanogramaState.feito);
    expect(p.partial, isFalse);
    expect(p.done, isTrue);
    expect(p.doneByNames, ['Ana', 'Rui']);
  });

  test('done as a whole marks every gôndola; por fazer clears it all', () {
    final p = _p();
    markGondola(p, 'a', true, ['Ana'], _at);
    markWhole(p, ['Rui'], _at);
    expect(planogramaState(p), PlanogramaState.feito);
    expect(gondolaDone(p, 'c'), isTrue);
    expect(p.partial, isFalse);
    clearDone(p);
    expect(planogramaState(p), PlanogramaState.porFazer);
    expect(gondolaDone(p, 'a'), isFalse);
    expect(p.doneByNames, isEmpty);
  });

  test('a new PDF keeps the gôndolas, keeps the old version, starts again', () {
    final p = _p();
    markGondola(p, 'a', true, ['Ana'], _at);
    replacePdf(
      p,
      pdfRef: 'photo:y.pdf',
      pageCount: 9,
      startPage: 3,
      by: 'Rui',
      at: _at,
    );
    expect(p.pdfRef, 'photo:y.pdf');
    expect(p.startPage, 3);
    expect(p.pageCount, 9);
    expect(p.gondolas.map((g) => g.item), ['a', 'b', 'c']);
    expect(p.gondolas.every((g) => !g.done), isTrue);
    expect(planogramaState(p), PlanogramaState.porFazer);
    expect(p.history, hasLength(1));
    expect(p.history.single.pdfRef, 'photo:x.pdf');
    expect(p.history.single.doneByNames, ['Ana']);
    expect(p.history.single.replacedBy, 'Rui');
  });

  test('the planogramas a gôndola belongs to', () {
    final a = _p();
    final b = _p(gondolas: const [('c', 1), ('d', 1)]);
    final c = _p(gondolas: const [('d', 1)]);
    expect(planogramasOf('c', [a, b, c]), [a, b]);
    expect(planogramasOf('x', [a, b, c]), isEmpty);
  });

  test('planogramasByItem answers planogramasOf for every gôndola', () {
    final a = _p(gondolas: const [('c', 1), ('c', 1), ('e', 1)]);
    final b = _p(gondolas: const [('c', 1), ('d', 1)]);
    final c = _p(gondolas: const [('d', 1)]);
    final by = planogramasByItem([a, b, c]);
    for (final uuid in ['c', 'd', 'e']) {
      expect(by[uuid], planogramasOf(uuid, [a, b, c]));
    }
    expect(by['x'], isNull);
  });

  test('JSON round trip, and defaults for missing fields', () {
    final p = _p();
    markGondola(p, 'a', true, ['Ana'], _at);
    replacePdf(
      p,
      pdfRef: 'photo:y.pdf',
      pageCount: 9,
      startPage: 3,
      by: 'R',
      at: _at,
    );
    markGondola(p, 'b', true, ['Rui'], _at);
    final json = jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>;
    expect(MapaPlanograma.fromJson(json).toJson(), p.toJson());
    final empty = MapaPlanograma.fromJson(const {});
    expect(empty.startPage, 1);
    expect(empty.gondolas, isEmpty);
    expect(empty.history, isEmpty);
  });
}
