import 'auto_mark.dart';
import 'local_row.dart';
import 'not_done.dart';
import 'task_merge.dart';
import 'validades.dart';

class DailyTasks with SyncFields {
  DailyTasks();

  factory DailyTasks.fromJson(Map<String, dynamic> j) {
    final t = DailyTasks()
      ..serviceDay = dateFromJsonOr(j['serviceDay'], noDate)
      ..kiwiAbertura = boolFromJson(j['kiwiAbertura'])
      ..kiwiAberturaBy = stringOrNull(j['kiwiAberturaBy'])
      ..kiwiAberturaByNames = stringsFromJson(j['kiwiAberturaByNames'])
      ..alteracoesPreco = boolFromJson(j['alteracoesPreco'])
      ..alteracoesPrecoBy = stringOrNull(j['alteracoesPrecoBy'])
      ..alteracoesPrecoByNames = stringsFromJson(j['alteracoesPrecoByNames'])
      ..alteracoesPrecoCount = intFromJson(j['alteracoesPrecoCount'])
      ..verificacaoTemperaturas = boolFromJson(j['verificacaoTemperaturas'])
      ..verificacaoTemperaturasBy = stringOrNull(j['verificacaoTemperaturasBy'])
      ..verificacaoTemperaturasByNames = stringsFromJson(
        j['verificacaoTemperaturasByNames'],
      )
      ..preenchimentoQuadro = boolFromJson(j['preenchimentoQuadro'])
      ..preenchimentoQuadroBy = stringOrNull(j['preenchimentoQuadroBy'])
      ..preenchimentoQuadroByNames = stringsFromJson(
        j['preenchimentoQuadroByNames'],
      )
      ..verificacaoValidades = boolFromJson(j['verificacaoValidades'])
      ..verificacaoValidadesBy = stringOrNull(j['verificacaoValidadesBy'])
      ..verificacaoValidadesByNames = stringsFromJson(
        j['verificacaoValidadesByNames'],
      )
      ..verificacaoValidadesCount = intFromJson(j['verificacaoValidadesCount'])
      ..validadesNoite = boolFromJson(j['validadesNoite'])
      ..validadesNoiteByNames = stringsFromJson(j['validadesNoiteByNames'])
      ..validadesNoiteCount = intFromJson(j['validadesNoiteCount'])
      ..validadesManhaLeft = intFromJson(j['validadesManhaLeft'])
      ..validadesManhaCarried = intFromJson(j['validadesManhaCarried'])
      ..validadesNoiteLeft = intFromJson(j['validadesNoiteLeft'])
      ..validadesNoiteCarried = intFromJson(j['validadesNoiteCarried'])
      ..listaVisivel = boolFromJson(j['listaVisivel'])
      ..listaVisivelByNames = stringsFromJson(j['listaVisivelByNames'])
      ..listaAutomatica = boolFromJson(j['listaAutomatica'])
      ..listaAutomaticaByNames = stringsFromJson(j['listaAutomaticaByNames'])
      ..reuniaoTarde = boolFromJson(j['reuniaoTarde'])
      ..reuniaoTardeByNames = stringsFromJson(j['reuniaoTardeByNames'])
      ..reuniaoNoite = boolFromJson(j['reuniaoNoite'])
      ..reuniaoNoiteByNames = stringsFromJson(j['reuniaoNoiteByNames'])
      ..kiwiFecho = boolFromJson(j['kiwiFecho'])
      ..kiwiFechoBy = stringOrNull(j['kiwiFechoBy'])
      ..kiwiFechoByNames = stringsFromJson(j['kiwiFechoByNames'])
      ..backdatedTaskKeys = stringsFromJson(j['backdatedTaskKeys'])
      ..notDone = notDoneMapFromJson(j['notDone'])
      ..autoMarks = autoMarkMapFromJson(j['autoMarks'])
      ..pendingCounts = stringsFromJson(j['pendingCounts'])
      ..taskStamps = taskStampMapFromJson(j['taskStamps'])
      ..lastUpdatedAt = dateFromJson(j['lastUpdatedAt']);
    syncFieldsFromJson(t, j);
    return t;
  }

  late DateTime serviceDay;

  bool kiwiAbertura = false;

  /// Legacy — kept for historical read fallback only, do not write.
  String? kiwiAberturaBy;
  List<String> kiwiAberturaByNames = [];
  bool alteracoesPreco = false;

  /// Legacy — kept for historical read fallback only, do not write.
  String? alteracoesPrecoBy;
  List<String> alteracoesPrecoByNames = [];
  int alteracoesPrecoCount = 0;
  bool verificacaoTemperaturas = false;

  /// Legacy — kept for historical read fallback only, do not write.
  String? verificacaoTemperaturasBy;
  List<String> verificacaoTemperaturasByNames = [];
  bool preenchimentoQuadro = false;

  /// Legacy — kept for historical read fallback only, do not write.
  String? preenchimentoQuadroBy;
  List<String> preenchimentoQuadroByNames = [];

  /// Validades · Manhã (05–14, see `ValidadesTurno`); before the split, the
  /// single Verificação de Validades.
  bool verificacaoValidades = false;

  /// Legacy — kept for historical read fallback only, do not write.
  String? verificacaoValidadesBy;
  List<String> verificacaoValidadesByNames = [];
  int verificacaoValidadesCount = 0;

  /// Validades · Noite (19–05).
  bool validadesNoite = false;
  List<String> validadesNoiteByNames = [];
  int validadesNoiteCount = 0;

  /// Artigos left to check when the Manhã / Noite was marked (feita or não
  /// feita); they pass to the next window (see `nextValidadesWindow`).
  int validadesManhaLeft = 0;
  int validadesNoiteLeft = 0;

  /// Of each window's count, how many came from the window before.
  int validadesManhaCarried = 0;
  int validadesNoiteCarried = 0;

  /// The Lista Visível and the Lista Automática (since 0.98.0): ticked
  /// by a Listas 2.0 Visível or Automáticas send that day, by hand without
  /// a number, or by the app. Days before that only have the sends.
  bool listaVisivel = false;
  List<String> listaVisivelByNames = [];
  bool listaAutomatica = false;
  List<String> listaAutomaticaByNames = [];

  /// The Reunião at 14h and at 22h (since 0.102.0).
  bool reuniaoTarde = false;
  List<String> reuniaoTardeByNames = [];
  bool reuniaoNoite = false;
  List<String> reuniaoNoiteByNames = [];

  bool kiwiFecho = false;

  /// Legacy — kept for historical read fallback only, do not write.
  String? kiwiFechoBy;
  List<String> kiwiFechoByNames = [];

  /// Task keys (see the `timerKey` passed to `_completeTask`) that were marked done via the
  /// backdate flow rather than on this row's own service day.
  List<String> backdatedTaskKeys = [];

  /// Tasks marked "Não feita", by the same keys as [backdatedTaskKeys].
  Map<String, NotDone> notDone = {};

  /// Tasks the app marked done by itself, by the same keys (see `AutoMark`).
  Map<String, AutoMark> autoMarks = {};

  /// Done tasks whose number is still to be filled in (task keys; a
  /// Validades window's artigos left as `leftKey`).
  List<String> pendingCounts = [];

  /// When each task was marked and last corrected (see `TaskStamp`).
  Map<String, TaskStamp> taskStamps = {};

  DateTime? lastUpdatedAt;

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'serviceDay': dateToJson(serviceDay),
    'kiwiAbertura': kiwiAbertura,
    'kiwiAberturaBy': kiwiAberturaBy,
    'kiwiAberturaByNames': kiwiAberturaByNames,
    'alteracoesPreco': alteracoesPreco,
    'alteracoesPrecoBy': alteracoesPrecoBy,
    'alteracoesPrecoByNames': alteracoesPrecoByNames,
    'alteracoesPrecoCount': alteracoesPrecoCount,
    'verificacaoTemperaturas': verificacaoTemperaturas,
    'verificacaoTemperaturasBy': verificacaoTemperaturasBy,
    'verificacaoTemperaturasByNames': verificacaoTemperaturasByNames,
    'preenchimentoQuadro': preenchimentoQuadro,
    'preenchimentoQuadroBy': preenchimentoQuadroBy,
    'preenchimentoQuadroByNames': preenchimentoQuadroByNames,
    'verificacaoValidades': verificacaoValidades,
    'verificacaoValidadesBy': verificacaoValidadesBy,
    'verificacaoValidadesByNames': verificacaoValidadesByNames,
    'verificacaoValidadesCount': verificacaoValidadesCount,
    'validadesNoite': validadesNoite,
    'validadesNoiteByNames': validadesNoiteByNames,
    'validadesNoiteCount': validadesNoiteCount,
    'validadesManhaLeft': validadesManhaLeft,
    'validadesManhaCarried': validadesManhaCarried,
    'validadesNoiteLeft': validadesNoiteLeft,
    'validadesNoiteCarried': validadesNoiteCarried,
    'listaVisivel': listaVisivel,
    'listaVisivelByNames': listaVisivelByNames,
    'listaAutomatica': listaAutomatica,
    'listaAutomaticaByNames': listaAutomaticaByNames,
    'reuniaoTarde': reuniaoTarde,
    'reuniaoTardeByNames': reuniaoTardeByNames,
    'reuniaoNoite': reuniaoNoite,
    'reuniaoNoiteByNames': reuniaoNoiteByNames,
    'kiwiFecho': kiwiFecho,
    'kiwiFechoBy': kiwiFechoBy,
    'kiwiFechoByNames': kiwiFechoByNames,
    'backdatedTaskKeys': backdatedTaskKeys,
    'notDone': notDoneMapToJson(notDone),
    'autoMarks': autoMarkMapToJson(autoMarks),
    'pendingCounts': pendingCounts,
    'taskStamps': taskStampMapToJson(taskStamps),
    'lastUpdatedAt': dateToJson(lastUpdatedAt),
  };
}

/// The Validades fields of one window, read and written by [ValidadesTurno].
extension DailyTasksValidades on DailyTasks {
  /// Marked feita or não feita: its count no longer changes.
  bool validadesClosed(ValidadesTurno turno) => switch (turno) {
    ValidadesTurno.manha =>
      verificacaoValidades || notDone.containsKey('verificacao_validades'),
    ValidadesTurno.noite =>
      validadesNoite || notDone.containsKey('validades_noite'),
  };

  int validadesLeft(ValidadesTurno turno) => switch (turno) {
    ValidadesTurno.manha => validadesManhaLeft,
    ValidadesTurno.noite => validadesNoiteLeft,
  };

  int validadesCarried(ValidadesTurno turno) => switch (turno) {
    ValidadesTurno.manha => validadesManhaCarried,
    ValidadesTurno.noite => validadesNoiteCarried,
  };

  void setValidadesLeft(ValidadesTurno turno, int left) => switch (turno) {
    ValidadesTurno.manha => validadesManhaLeft = left,
    ValidadesTurno.noite => validadesNoiteLeft = left,
  };

  /// Adds [n] artigos from the window before to [turno]'s count.
  void carryInto(ValidadesTurno turno, int n) {
    switch (turno) {
      case ValidadesTurno.manha:
        verificacaoValidadesCount += n;
        validadesManhaCarried += n;
      case ValidadesTurno.noite:
        validadesNoiteCount += n;
        validadesNoiteCarried += n;
    }
  }
}
