import '../models/mapa.dart';
import '../models/mapa_planograma.dart';
import '../models/auto_mark.dart';
import '../models/auto2_entry.dart';
import '../models/aviso.dart';
import '../models/custom_task.dart';
import '../models/daily_tasks.dart';
import '../models/horario.dart';
import '../models/fornecedores.dart';
import '../models/info_contacts.dart';
import '../models/info_entry.dart';
import '../models/etiqueta.dart';
import '../models/reposicao.dart';
import '../models/inventory.dart';
import '../models/local_row.dart';
import '../models/not_done.dart';
import '../models/opening_list.dart';
import '../models/pedido.dart';
import '../models/person.dart';
import '../models/store_access.dart';
import '../models/teams.dart';
import '../models/truck_reception.dart';
import '../models/visivel2_entry.dart';
import '../models/weekly_tasks.dart';
import 'account_service.dart';
import 'document_service.dart';
import 'local_db.dart';
import 'photo_store.dart';
import 'simple_pdf.dart';
import 'sync_meta.dart';

/// Writes the demo's example store (all invented) into `LocalDb.instance`,
/// with dates around [now]'s service day so it always looks like today,
/// and signs the demo in as its Livre Serviço Chefe de Secção (day), with
/// no online database. Returns that person's `syncUuid`.
Future<String> seedDemo({DateTime? now}) async {
  final n = now ?? DateTime.now();
  final today = currentServiceDay(n);
  final db = LocalDb.instance;
  DateTime day(int offset, [int hour = 5, int minute = 0]) =>
      DateTime(today.year, today.month, today.day + offset, hour, minute);
  T stamped<T extends SyncedRow>(T row) {
    SyncMeta.stamp(row);
    return row;
  }

  int minutes(int h, [int m = 0]) => h * 60 + m;

  Person person(
    String name,
    String? team,
    Role role, {
    Genero genero = Genero.masculino,
    String? turno,
    List<int> folgas = const [6, 7],
    int start = 6,
    int end = 14,
    int hours = 40,
    bool partTime = false,
    bool permanencia = false,
    DateTime? hired,
    (int, int)? birthday,
    Ausencia? away,
    String number = '',
  }) => stamped(
    Person()
      ..fullName = name
      ..collaboratorNumber = number
      ..createdAt = day(-200)
      ..team = team
      ..role = role.name
      ..turno = turno
      ..genero = genero
      ..folgas = [...folgas]
      ..shiftStart = minutes(start)
      ..shiftEnd = minutes(end)
      ..weeklyHours = hours
      ..partTime = partTime
      ..permanencia = permanencia
      ..hireDate = hired ?? day(-900)
      ..storeStartDate = hired ?? day(-700)
      ..birthDay = birthday?.$2
      ..birthMonth = birthday?.$1
      ..ausencias = [?away],
  );

  Ausencia ausencia(AusenciaTipo tipo, int from, int to) => Ausencia()
    ..tipo = tipo
    ..start = day(from, 0)
    ..end = day(to, 0);

  const f = Genero.feminino;
  final me = person(
    'Sofia Almeida',
    livreServicoId,
    Role.chefeSeccao,
    genero: f,
    turno: 'dia',
    number: '10234',
    permanencia: true,
    folgas: [7],
    hours: 40,
  );
  final people = [
    me,
    person(
      'Ricardo Matos',
      livreServicoId,
      Role.chefeSeccao,
      turno: 'noite',
      start: 22,
      end: 6,
      folgas: [1, 2],
    ),
    person(
      'Inês Rodrigues',
      livreServicoId,
      Role.segundaLinha,
      genero: f,
      turno: 'dia',
      birthday: (today.month, today.day),
      folgas: [3, 7],
    ),
    person('João Pereira', livreServicoId, Role.operador, turno: 'dia'),
    person(
      'Beatriz Costa',
      livreServicoId,
      Role.operador,
      genero: f,
      turno: 'dia',
      start: 7,
      end: 11,
      hours: 20,
      partTime: true,
      hired: day(-14),
    ),
    person(
      'Tiago Fernandes',
      livreServicoId,
      Role.operador,
      turno: 'dia',
      away: ausencia(AusenciaTipo.ferias, -2, 5),
    ),
    person(
      'Diogo Santos',
      livreServicoId,
      Role.operador,
      turno: 'noite',
      start: 22,
      end: 6,
      folgas: [4, 5],
    ),
    person(
      'Carla Mendes',
      livreServicoId,
      Role.operador,
      genero: f,
      turno: 'noite',
      start: 22,
      end: 6,
      hired: day(-90),
      folgas: [1, 7],
    ),
    person(
      'Helena Marques',
      gerenciaId,
      Role.gerente,
      genero: f,
      start: 9,
      end: 18,
      permanencia: true,
    ),
    person('Paulo Ribeiro', gerenciaId, Role.gestorArea, start: 8, end: 17),
    person(
      'Ana Lopes',
      gerenciaId,
      Role.secretaria,
      genero: f,
      start: 9,
      end: 17,
    ),
    person('Nuno Carvalho', 'talho', Role.chefeSeccao, start: 7, end: 16),
    person('Rui Gomes', 'talho', Role.operador, start: 7, end: 15),
    person(
      'Marta Pinto',
      'peixaria',
      Role.chefeSeccao,
      genero: f,
      start: 7,
      end: 16,
      away: ausencia(AusenciaTipo.baixa, -4, 10),
    ),
    person('Hugo Teixeira', 'peixaria', Role.segundaLinha, start: 8, end: 16),
    person('Luís Moreira', 'padaria', Role.chefeSeccao, start: 4, end: 12),
    person(
      'Patrícia Sousa',
      'frente_de_loja',
      Role.supervisor,
      genero: f,
      start: 8,
      end: 17,
    ),
    person(
      'Joana Silva',
      'frente_de_loja',
      Role.operador,
      genero: f,
      start: 14,
      end: 22,
      partTime: true,
      hours: 30,
    ),
  ];
  String uuid(String name) =>
      people.firstWhere((p) => p.fullName == name).syncUuid;
  List<String> team(String teamId, {String? turno}) => [
    for (final p in people)
      if (p.team == teamId &&
          (turno == null || p.turno == turno) &&
          p.syncUuid != me.syncUuid)
        p.syncUuid,
  ];

  final daily = stamped(
    DailyTasks()
      ..serviceDay = today
      ..kiwiAbertura = true
      ..kiwiAberturaByNames = ['Inês Rodrigues']
      ..verificacaoTemperaturas = true
      ..verificacaoTemperaturasByNames = ['João Pereira']
      ..alteracoesPreco = true
      ..alteracoesPrecoByNames = ['Sofia Almeida', 'Inês Rodrigues']
      ..alteracoesPrecoCount = 46
      ..verificacaoValidades = true
      ..verificacaoValidadesByNames = ['Beatriz Costa']
      ..verificacaoValidadesCount = 12
      ..validadesManhaCarried = 3
      ..validadesManhaLeft = 4
      ..validadesNoiteCount = 4
      ..validadesNoiteCarried = 4
      // Ticked by the Visível and the Automáticas sent below.
      ..listaVisivel = true
      ..listaVisivelByNames = ['Inês Rodrigues']
      ..listaAutomatica = true
      ..listaAutomaticaByNames = ['João Pereira']
      // Marked by the app from the horário, waiting to be confirmed.
      ..autoMarks = {'kiwi_abertura': AutoMark(at: day(0, 9))}
      ..lastUpdatedAt = day(0, 9, 40),
  );
  final yesterday = stamped(
    DailyTasks()
      ..serviceDay = day(-1)
      ..kiwiAbertura = true
      ..kiwiAberturaByNames = ['Sofia Almeida']
      ..verificacaoTemperaturas = true
      ..verificacaoTemperaturasByNames = ['João Pereira']
      ..preenchimentoQuadro = true
      ..preenchimentoQuadroByNames = ['Inês Rodrigues']
      ..verificacaoValidades = true
      ..verificacaoValidadesByNames = ['Inês Rodrigues']
      ..validadesNoite = true
      ..validadesNoiteByNames = ['Carla Mendes']
      ..validadesNoiteCount = 9
      ..validadesNoiteLeft = 3
      ..kiwiFecho = true
      ..kiwiFechoByNames = ['Ricardo Matos']
      ..reuniaoTarde = true
      ..reuniaoTardeByNames = [
        'Sofia Almeida',
        'Inês Rodrigues',
        'João Pereira',
        'Beatriz Costa',
        'Carla Mendes',
      ]
      ..reuniaoNoite = true
      ..reuniaoNoiteByNames = ['Ricardo Matos', 'Carla Mendes']
      ..listaAutomatica = true
      ..listaAutomaticaByNames = ['Sofia Almeida']
      // Marked by the app; its itens picados are still to be filled in.
      ..listaVisivel = true
      ..listaVisivelByNames = ['João Pereira']
      ..pendingCounts = ['lista_visivel']
      ..autoMarks = {
        'lista_visivel': AutoMark(at: day(-1, 14)),
        'preenchimento_quadro': AutoMark(at: day(-1, 14)),
        'kiwi_fecho': AutoMark(
          at: day(-1, 22),
          confirmedByNames: ['Sofia Almeida'],
          confirmedAt: day(0, 7, 30),
        ),
      }
      ..notDone = {
        'alteracoes_preco': NotDone(
          byNames: ['Sofia Almeida'],
          reason: 'Faltaram as etiquetas novas na entrega',
          at: day(-1, 16),
        ),
      },
  );
  final weekly = stamped(
    WeeklyTasks()
      ..serviceWeek = currentServiceWeek(n)
      ..verificar1a = true
      ..verificar1aByNames = ['Inês Rodrigues']
      ..verificar1aCount = 18
      // Marked by the app; its number is still to be filled in.
      ..verificar4a = true
      ..verificar4aByNames = ['Inês Rodrigues', 'João Pereira']
      ..autoMarks = {'verificar_4a': AutoMark(at: day(0, 5))}
      ..pendingCounts = ['verificar_4a'],
  );
  final opening = stamped(
    OpeningList()
      ..serviceDay = today
      ..createdByNames = ['Sofia Almeida']
      ..congelados = 6
      ..congeladosDoneAt = day(0, 7, 15)
      ..congeladosByNames = ['João Pereira']
      ..opls = 4
      ..naoPereciveis = 9,
  );
  final auto2 = [
    // The acertos de stock: quebra and benefício in cents, none on Bebidas.
    for (final (item, value, porTratar, semStock, acertos, at, by) in [
      (Auto2Item.mercearia, 14, 2, 1, (345, 0), day(0, 7, 40), 'João Pereira'),
      (Auto2Item.bebidas, 6, 0, 0, null, day(0, 8, 5), 'Inês Rodrigues'),
      (Auto2Item.leiteOvos, 3, 0, 2, (120, 89), day(0, 8, 20), 'João Pereira'),
    ])
      stamped(
        Auto2Entry()
          ..createdAt = at
          ..item = item.name
          ..value = value
          ..porTratar = porTratar
          ..semStock = semStock
          ..houveAcertos = acertos != null
          ..acertosQuebraCents = acertos?.$1 ?? 0
          ..acertosBeneficioCents = acertos?.$2 ?? 0
          ..byNames = [by],
      ),
  ];
  final visivel2 = stamped(
    Visivel2Entry()
      ..createdAt = day(0, 9, 30)
      ..serviceDay = today
      ..itens = 37
      ..byNames = ['Inês Rodrigues'],
  );
  final customTask = stamped(
    CustomTask()
      ..title = 'Repor sacos nas caixas'
      ..frequency = CustomTaskFrequency.daily
      ..createdAt = day(-30),
  );

  PalletCount pallets(String department, int total, [int mistas = 0]) =>
      PalletCount()
        ..department = department
        ..total = total
        ..mistas = mistas;
  final trucks = [
    stamped(
      TruckReception()
        ..arrivalTime = day(-1, 6, 20)
        ..type = TruckType.naoPereciveis
        ..createdByNames = ['Sofia Almeida']
        ..pallets = [
          pallets('mercearia', 8, 2),
          pallets('bebidas', 5),
          pallets('dph', 3, 1),
        ]
        ..expositores = [
          Expositor()
            ..amount = 2
            ..content = 'Azeite em promoção',
        ],
    ),
    stamped(
      TruckReception()
        ..arrivalTime = day(-1, 21, 40)
        ..type = TruckType.pereciveis
        ..createdByNames = ['Ricardo Matos']
        ..pallets = [
          pallets('iogurtes', 4),
          pallets('charcutaria', 2),
          pallets('fruta', 6, 1),
        ]
        ..issues = 'Uma palete de iogurtes com caixas amolgadas.',
    ),
    stamped(
      TruckReception()
        ..arrivalTime = day(-3, 6, 5)
        ..type = TruckType.naoPereciveis
        ..createdByNames = ['Inês Rodrigues']
        ..pallets = [pallets('mercearia', 10, 3), pallets('bazar', 2)],
    ),
  ];
  final inventories = [
    stamped(
      Inventory()
        ..name = 'Bebidas espirituosas'
        ..code = 'INV-0412'
        ..valueCents = 1834550
        ..createdAt = day(-6, 8)
        ..startedAt = day(-6, 8)
        ..finishedAt = day(-6, 11)
        ..finalValueCents = 1829120
        ..createdByNames = ['Sofia Almeida'],
    ),
    stamped(
      Inventory()
        ..name = 'Higiene oral'
        ..code = 'INV-0418'
        ..valueCents = 412300
        ..createdAt = day(0, 8)
        ..startedAt = day(0, 8, 30)
        ..createdByNames = ['Inês Rodrigues'],
    ),
    // Planned by the chefe, still to do.
    stamped(
      Inventory()
        ..name = 'Conservas de peixe'
        ..code = '4471'
        ..valueCents = 0
        ..createdAt = day(-2, 9)
        ..plannedAt = day(-2, 9)
        ..plannedBy = me.fullName
        ..dueDate = day(-1, 0),
    ),
    stamped(
      Inventory()
        ..name = 'Café e cápsulas'
        ..code = '4502'
        ..valueCents = 0
        ..createdAt = day(-1, 10)
        ..plannedAt = day(-1, 10)
        ..plannedBy = me.fullName
        ..dueDate = day(3, 0),
    ),
  ];
  final etiquetas = [
    stamped(
      Etiqueta()
        ..code = '5601312045127'
        ..normalCount = 0
        ..promoCount = 4
        ..note = 'Azeite 75 cl, topo do corredor 3'
        ..createdAt = day(0, 7, 40)
        ..createdBy = me.fullName,
    ),
    stamped(
      Etiqueta()
        ..code = '5600380887215'
        ..normalCount = 2
        ..promoCount = 2
        ..createdAt = day(0, 9, 15)
        ..createdBy = 'Inês Rodrigues',
    ),
    stamped(
      Etiqueta()
        ..code = '5601009971134'
        ..normalCount = 3
        ..createdAt = day(-1, 16)
        ..createdBy = me.fullName
        ..doneAt = day(-1, 18)
        ..doneBy = 'Inês Rodrigues',
    ),
  ];
  Reposicao reposicao(
    DateTime at,
    List<String> names,
    String department, {
    int paletes = 0,
    int meias = 0,
    int carrinhos = 0,
  }) => stamped(
    Reposicao()
      ..at = at
      ..names = names
      ..department = department
      ..paletes = paletes
      ..meiasPaletes = meias
      ..carrinhos = carrinhos,
  );
  final reposicoes = [
    reposicao(day(-1, 7, 30), ['João Pereira'], 'mercearia', paletes: 5),
    reposicao(
      day(-1, 9),
      ['Inês Rodrigues', 'João Pereira'],
      'bebidas',
      paletes: 4,
      carrinhos: 1,
    ),
    reposicao(day(-1, 10, 15), [me.fullName], 'dph', paletes: 2, meias: 1),
    reposicao(day(0, 6, 40), ['João Pereira'], 'mercearia', carrinhos: 3),
    reposicao(day(0, 8, 10), ['Inês Rodrigues'], 'bazar', meias: 2),
  ];
  final pedidos = [
    stamped(
      Pedido()
        ..numero = '4500123987'
        ..supplier = 'Lactogal'
        ..createdAt = day(-6)
        ..expectedDate = day(-3, 0),
    ),
    stamped(
      Pedido()
        ..numero = '4500124410'
        ..supplier = 'Sumol+Compal'
        ..createdAt = day(-2)
        ..expectedDate = day(1, 0),
    ),
    stamped(
      Pedido()
        ..numero = '4500122001'
        ..supplier = 'Delta Cafés'
        ..createdAt = day(-10)
        ..expectedDate = day(-7, 0)
        ..finishedAt = day(-7, 10),
    ),
  ];
  // The plan: a 30 × 22 m store (cells of 50 cm), the armazém top right.
  MapaItem item(
    MapaItemKind kind,
    CellRect rect, {
    String name = '',
    int turns = 0,
    List<Planograma> planogramas = const [],
    List<String> expositores = const [],
    int paletes = 0,
    int meias = 0,
    String? contents,
  }) => stamped(
    MapaItem()
      ..name = name
      ..kind = kind
      ..rect = rect
      ..turns = turns
      ..planogramas = [...planogramas]
      ..expositores = [...expositores]
      ..paletes = paletes
      ..meiasPaletes = meias
      ..contents = contents
      ..createdAt = day(-30),
  );
  Planograma feito(String name, String who, int daysAgo) => Planograma(
    name: name,
    done: true,
    doneByNames: [who],
    doneAt: day(-daysAgo, 10),
  );
  // Two one-sided gôndolas back to back: the named one faces left.
  List<MapaItem> gondolas(int x, String name, List<Planograma> planogramas) => [
    item(
      MapaItemKind.gondola,
      (x: x, y: 10, w: 1, h: 24),
      name: name,
      turns: 1,
      planogramas: planogramas,
    ),
    item(MapaItemKind.gondola, (x: x + 1, y: 10, w: 1, h: 24), turns: 3),
  ];
  final higiene = gondolas(26, 'Corredor 4 · Higiene', const []);
  final mapaItems = [
    item(
      MapaItemKind.mural,
      (x: 4, y: 2, w: 18, h: 1),
      name: 'Mural Lacticínios',
      planogramas: [feito('Iogurtes', 'Sofia Almeida', 4)],
    ),
    item(MapaItemKind.mural, (
      x: 24,
      y: 2,
      w: 20,
      h: 1,
    ), name: 'Mural Charcutaria'),
    ...gondolas(8, 'Corredor 1 · Mercearia', [
      feito('Massas', 'Inês Rodrigues', 3),
      Planograma(name: 'Arroz'),
      Planograma(name: 'Azeites'),
    ]),
    ...gondolas(14, 'Corredor 2 · Bebidas', [
      feito('Águas', 'João Pereira', 2),
      feito('Refrigerantes', 'João Pereira', 2),
    ]),
    ...gondolas(20, 'Corredor 3 · Limpeza', [
      Planograma(name: 'Detergentes roupa'),
    ]),
    ...higiene,
    ...gondolas(32, 'Corredor 5 · Pequeno-almoço', [
      feito('Cereais', 'Inês Rodrigues', 6),
    ]),
    ...gondolas(38, 'Corredor 6 · Bazar', const []),
    item(
      MapaItemKind.topo,
      (x: 8, y: 34, w: 2, h: 1),
      name: 'Topo Promoções',
      expositores: ['Expositor Natal'],
      paletes: 1,
    ),
    item(
      MapaItemKind.topo,
      (x: 14, y: 34, w: 2, h: 1),
      expositores: ['Expositor Bolachas'],
      meias: 1,
    ),
    item(MapaItemKind.topo, (x: 20, y: 34, w: 2, h: 1)),
    item(MapaItemKind.topo, (x: 26, y: 34, w: 2, h: 1)),
    for (final y in const [18, 22, 26, 30])
      item(
        MapaItemKind.arca,
        (x: 58, y: y, w: 2, h: 4),
        name: y == 18 ? 'Congelados' : '',
        turns: 1,
        planogramas: y == 18 ? [Planograma(name: 'Gelados')] : const [],
      ),
    item(
      MapaItemKind.ilha,
      (x: 46, y: 36, w: 6, h: 4),
      name: 'Ilha Bazar',
      planogramas: [feito('Bazar Natal', 'Sofia Almeida', 1)],
    ),
    for (final x in const [8, 14, 20, 26])
      item(MapaItemKind.caixa, (x: x, y: 40, w: 5, h: 2)),
    for (final x in const [11, 23, 35])
      item(MapaItemKind.coluna, (x: x, y: 21, w: 2, h: 2)),
    item(MapaItemKind.porta, (x: 30, y: 44, w: 2, h: 2), turns: 2),
    item(MapaItemKind.porta, (x: 32, y: 44, w: 2, h: 2), turns: 2),
    item(MapaItemKind.porta, (x: 52, y: 12, w: 2, h: 2), turns: 2),
    for (final (x, what) in const [
      (50, 'Águas 1,5 L'),
      (53, 'Leite UHT meio-gordo'),
      (56, 'Papel higiénico'),
    ])
      item(
        MapaItemKind.palete,
        (x: x, y: 4, w: 3, h: 2),
        paletes: 1,
        contents: what,
      ),
  ];
  MapaParede wall(int x1, int y1, int x2, int y2) =>
      stamped(MapaParede.between((x1: x1, y1: y1, x2: x2, y2: y2)));
  final mapaParedes = [
    wall(2, 2, 62, 2),
    wall(62, 2, 62, 46),
    wall(2, 46, 62, 46),
    wall(2, 2, 2, 46),
    wall(48, 2, 48, 14),
    wall(48, 14, 62, 14),
  ];
  InfoEntry info(
    String bucket,
    String title,
    String description, {
    String? group,
    String? phone,
  }) => stamped(
    InfoEntry()
      ..bucket = bucket
      ..title = title
      ..description = description
      ..group = group
      ..phone = phone
      ..createdAt = day(-60),
  );
  final infos = [
    info('loja_horario', 'Horário', 'Todos os dias, 8h00 às 21h00'),
    info('loja_morada', 'Morada', 'Rua das Flores, 120, Lisboa'),
    info(
      contactsBucket,
      'Manutenção (frio)',
      'Avarias de arcas e câmaras',
      group: 'Manutenção',
      phone: '210 000 000',
    ),
    info(
      contactsBucket,
      'Entreposto',
      'Dúvidas sobre entregas',
      group: 'Logística',
      phone: '210 000 001',
    ),
    info(
      'suporte_avarias',
      'Arca 3 dos congelados',
      'Não chega aos -18 ºC. Técnico pedido.',
    ),
    // Invented suppliers and codes.
    for (final (name, code, note) in [
      ('Lacticínios do Vale', '104233', 'Iogurtes e queijos · terças'),
      ('Bebidas Atlântico', '118702', 'Águas e sumos'),
      ('Padaria Serra Nova', '120415', 'Pão embalado · todos os dias'),
      ('Detergentes Brilho', '131088', ''),
    ])
      info(fornecedoresBucket, name, note)..code = code,
  ];

  final received = stamped(
    Aviso()
      ..text =
          'Amanhã há visita da área: confirmem as validades e o quadro '
          'antes das 9h.'
      ..sentAt = day(0, 8, 10)
      ..fromPersonId = uuid('Paulo Ribeiro')
      ..fromName = 'Paulo Ribeiro'
      ..toPersonIds = [me.syncUuid, ...team(livreServicoId)],
  );
  final sent = stamped(
    Aviso()
      ..text = 'Atualizem as vossas folgas de novembro até sexta.'
      ..sentAt = day(-1, 15, 30)
      ..fromPersonId = me.syncUuid
      ..fromName = me.fullName
      ..toPersonIds = team(livreServicoId, turno: 'dia'),
  );
  final vistos = [
    for (final id in sent.toPersonIds.take(2))
      stamped(
        AvisoVisto()
          ..avisoId = sent.syncUuid
          ..personId = id
          ..seenAt = day(-1, 16),
      ),
  ];

  // This month's and next month's horário for Livre Serviço, as if imported
  // from the Excel file: codes like the file's ("0614" is 06:00–14:00),
  // each person on their own shift (the day operadores on 13:00–22:00 every
  // other week), off on their folgas.
  String hh(int m) => (m ~/ 60 % 24).toString().padLeft(2, '0');
  final livreServico = [
    for (final p in people)
      if (p.team == livreServicoId) p,
  ];
  HorarioMes horarioFor(DateTime month) {
    final first = DateTime(month.year, month.month, 0);
    final columns = DateTime(month.year, month.month + 1, 0).day + 4;
    final codigos = <String, ({int entrada, int saida})>{};
    String codeFor(int start, int end) {
      final code = '${hh(start)}${hh(end)}';
      codigos[code] = (entrada: start, saida: end);
      return code;
    }

    return stamped(
      HorarioMes()
        ..month = month
        ..firstDay = first
        ..linhas = [
          for (final p in livreServico)
            HorarioLinha()
              ..nome = p.fullName
              ..grupo = p.turno == 'noite' ? 'Noite' : 'Dia'
              ..personId = p.syncUuid
              ..codigos = [
                for (var i = 0; i < columns; i++)
                  () {
                    final d = DateTime(first.year, first.month, first.day + i);
                    if (p.folgas.contains(d.weekday)) return 'FO';
                    final lateWeek =
                        p.turno != 'noite' &&
                        roleOf(p) == Role.operador &&
                        !p.partTime &&
                        (d.difference(DateTime(2026)).inDays ~/ 7).isOdd;
                    return lateWeek
                        ? codeFor(minutes(13), minutes(22))
                        : codeFor(p.shiftStart!, p.shiftEnd!);
                  }(),
              ],
        ]
        ..codigos = codigos
        ..importedAt = day(-20, 10)
        ..importedBy = me.fullName,
    );
  }

  final horarios = [
    horarioFor(DateTime(today.year, today.month)),
    horarioFor(DateTime(today.year, today.month + 1)),
  ];

  // Changes made in the app: João off sick today, Inês called in on her
  // next folga.
  HorarioAlteracao change(Person p, DateTime d, String code, String file) {
    final hours = horarios.first.codigos[code];
    return stamped(
      HorarioAlteracao()
        ..date = d
        ..personId = p.syncUuid
        ..code = code
        ..entrada = hours?.entrada
        ..saida = hours?.saida
        ..fileCode = file
        ..changedBy = me.fullName
        ..changedAt = day(0, 7, 40),
    );
  }

  Person named(String name) => people.firstWhere((p) => p.fullName == name);
  final joao = named('João Pereira');
  final ines = named('Inês Rodrigues');
  final inesFolga = [
    for (var i = 1; i < 8; i++)
      DateTime(today.year, today.month, today.day + i),
  ].firstWhere((d) => ines.folgas.contains(d.weekday));
  final inesShift = '${hh(ines.shiftStart!)}${hh(ines.shiftEnd!)}';
  final alteracoes = [
    change(
      joao,
      today,
      'A',
      joao.folgas.contains(today.weekday)
          ? 'FO'
          : '${hh(joao.shiftStart!)}${hh(joao.shiftEnd!)}',
    ),
    change(ines, inesFolga, inesShift, 'FO'),
  ];

  await db.transaction(() async {
    await db.persons.putAll(people);
    await db.horarioMeses.putAll(horarios);
    await db.horarioAlteracoes.putAll(alteracoes);
    await db.dailyTasks.putAll([daily, yesterday]);
    await db.weeklyTasks.put(weekly);
    await db.openingLists.put(opening);
    await db.auto2Entries.putAll(auto2);
    await db.visivel2Entries.put(visivel2);
    await db.customTasks.put(customTask);
    await db.truckReceptions.putAll(trucks);
    await db.inventories.putAll(inventories);
    await db.etiquetas.putAll(etiquetas);
    await db.reposicoes.putAll(reposicoes);
    await db.pedidos.putAll(pedidos);
    await db.mapaItems.putAll(mapaItems);
    await db.mapaParedes.putAll(mapaParedes);
    await db.infoEntries.putAll(infos);
    await db.avisos.putAll([received, sent]);
    await db.avisoVistos.putAll(vistos);
  });

  // A planograma in PDF over Corredor 4: two detail pages, then one page
  // for the first side and two for the other; the first side done.
  final pdf = simplePdfPages([
    (
      title: 'Planograma Higiene',
      lines: const ['Exemplo da demonstração.', '', '# Corredor 4'],
    ),
    (
      title: 'Lista de artigos',
      lines: const ['Champôs, geles, desodorizantes'],
    ),
    (title: 'Gôndola 1', lines: const ['Champôs']),
    (title: 'Gôndola 2 (1/2)', lines: const ['Geles de banho']),
    (title: 'Gôndola 2 (2/2)', lines: const ['Desodorizantes']),
  ]);
  final planograma = MapaPlanograma()
    ..name = 'Higiene'
    ..pdfRef = await PhotoStore.instance.addPdf(pdf)
    ..pageCount = 5
    ..startPage = 3
    ..createdAt = day(-5)
    ..createdBy = 'Inês Rodrigues';
  for (final i in higiene) {
    toggleGondola(planograma, i.syncUuid);
  }
  setGondolaPages(planograma, higiene.last.syncUuid, 2);
  markGondola(planograma, higiene.first.syncUuid, true, const [
    'Inês Rodrigues',
  ], day(-1, 11));
  await db.mapaPlanogramas.put(stamped(planograma));

  AccountService.instance.store = (
    id: 'demo',
    name: 'Loja Demonstração',
    role: StoreRole.editor,
    personId: me.syncUuid,
    pending: false,
    access: StoreAccess(
      admin: false,
      level: 3,
      team: livreServicoId,
      personId: me.syncUuid,
    ),
  );
  DocumentService.instance
    ..remote = MemoryDocumentRemote({
      'Receção de mercadoria': simplePdf('Receção de mercadoria', const [
        'Documento de exemplo da demonstração.',
        '',
        '# Antes de abrir o camião',
        '1. Confirmar a matrícula e a hora de chegada.',
        '2. Verificar se os selos estão intactos.',
        '',
        '# Descarga',
        '3. Contar as paletes por departamento.',
        '4. Separar o vasilhame a devolver.',
        '5. Registar a receção na aplicação (Camiões).',
      ]),
      'Regras de segurança': simplePdf('Regras de segurança', const [
        'Documento de exemplo da demonstração.',
        '',
        '# Na loja',
        '- Corredores e saídas de emergência sempre livres.',
        '- Usar o porta-paletes só com formação.',
        '- Calçado de proteção no armazém e no cais.',
        '',
        '# Em caso de acidente',
        '- Avisar a chefia de imediato.',
        '- Registar o que aconteceu no próprio dia.',
      ]),
    })
    ..canManage = false;
  return me.syncUuid;
}
