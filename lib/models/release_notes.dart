/// What a version brought, in words for the people using the app (not the
/// CHANGELOG's): shown once in the "Novidades" popup after an update.
typedef ReleaseNote = ({String version, List<String> items});

/// Newest first. Only versions worth telling everyone about get an entry
/// (a small fix needs none, and then no popup shows for it); add one in the
/// commit that bumps [appVersion] when it does.
const releaseNotes = <ReleaseNote>[
  (
    version: '0.125.0',
    items: [
      'Novo: Reposição. Registe quem repôs o quê: o departamento e quantas '
          'paletes, meias paletes e carrinhos.',
      'Hoje mostra o total de cada departamento ao lado das paletes que os '
          'camiões trouxeram, e o total de cada pessoa.',
    ],
  ),
  (
    version: '0.124.0',
    items: [
      'Novo: Etiquetas. Leia o código de barras de um artigo com a câmara '
          '(ou escreva-o), diga quantas etiquetas normais e de promoção são '
          'precisas, e fica na lista até alguém as fazer.',
      'Enquanto houver etiquetas por fazer, o Início mostra quantas.',
    ],
  ),
  (
    version: '0.123.0',
    items: [
      'Mapa da loja: tocar numa gôndola mostra só o essencial: abrir a '
          'página dela do planograma, o PDF inteiro, marcar a parte dela '
          'como feita e as notas.',
      'Mapa da loja: tocar numa palete ou meia palete mostra o que tem, e '
          'qualquer um o pode escrever.',
      'Planogramas: uma gôndola pode ter as páginas que forem precisas, '
          'não só uma ou duas.',
    ],
  ),
  (
    version: '0.122.0',
    items: [
      'Mapa da loja: os planogramas em PDF. Os chefes carregam o PDF, dizem '
          'em que página começam as gôndolas e tocam nelas no mapa pela '
          'ordem do planograma.',
      'Toque numa gôndola no mapa para ver só a página do planograma dela, '
          'e marque o planograma como feito, inteiro ou gôndola a gôndola.',
    ],
  ),
  (
    version: '0.121.0',
    items: ['Mapa da loja: novo item Ilha pequena, uma ilha de 1 × 1 m.'],
  ),
  (
    version: '0.118.1',
    items: [
      'Mapa da loja: a coluna tem 1 × 1 m. As já desenhadas ficam como '
          'estão.',
    ],
  ),
  (
    version: '0.118.0',
    items: [
      'Mapa da loja: novo item Expositor, de 0,5 × 0,5 m (um quadrado da '
          'grelha), com planogramas como os outros.',
      'Mapa da loja: novo item Topo refrigerado, um mural refrigerado do '
          'tamanho de um topo (1 × 0,5 m).',
      'Mapa da loja: a ilha tem mais meio metro, 2,9 × 1,6 m. As já '
          'desenhadas ficam como estão.',
    ],
  ),
  (
    version: '0.117.0',
    items: [
      'Mapa da loja: uma gôndola tem 2 m e uma meia gôndola 1 m (o mural '
          'refrigerado tem o tamanho de uma gôndola). As já desenhadas ficam '
          'como estão.',
      'Mapa da loja: ao colocar uma palete à frente de uma gôndola, ela fica '
          'a meio da frente da gôndola, metade por baixo dela, ao centro. As '
          'meias paletes também, uma em cada metade da gôndola: cabem duas.',
    ],
  ),
  (
    version: '0.116.0',
    items: [
      'Mapa da loja: com Apagar, arraste uma caixa à volta de vários itens '
          'e paredes para os apagar de uma vez (Desfazer volta a pô-los).',
      'Mapa da loja: com Mover, arraste uma caixa num sítio vazio para '
          'escolher vários itens e depois arraste um deles para os mover '
          'todos juntos.',
    ],
  ),
  (
    version: '0.115.0',
    items: [
      'Mapa da loja: ao colocar um item, uma seta mostra para onde fica '
          'virada a frente (a frente da gôndola, as portas do mural).',
      'Mapa da loja: o mural refrigerado tem o tamanho de uma gôndola, '
          '1 × 0,5 m.',
    ],
  ),
  (
    version: '0.114.0',
    items: [
      'Informações → Fornecedores: a lista dos fornecedores com os seus '
          'códigos. Procure pelo nome ou pelo código, copie o código com um '
          'toque e partilhe a lista por WhatsApp.',
    ],
  ),
  (
    version: '0.113.0',
    items: [
      'Mapa da loja: a planta é maior, 300 × 300 m.',
      'Mapa da loja: no computador, o botão do meio do rato arrasta a '
          'planta, com qualquer ferramenta, sem colocar itens.',
    ],
  ),
  (
    version: '0.112.0',
    items: [
      'Listas 2.0 → Automáticas: ao enviar cada secção, a aplicação pergunta '
          'se houve acertos de stock; se sim, escreva o valor em euros da '
          'quebra, do benefício ou dos dois, e a aplicação mostra o total '
          '(benefício menos quebra). Aparece na mensagem de WhatsApp, no '
          'Histórico e nas Estatísticas.',
    ],
  ),
  (
    version: '0.111.2',
    items: [
      'Mapa da loja: no computador, o item debaixo do rato fica verde '
          'quando um clique o abre.',
    ],
  ),
  (
    version: '0.111.0',
    items: [
      'Mapa da loja: todos os itens têm o tamanho real ao colocar: gôndola '
          '1 m (um módulo), meia gôndola 0,5 m, arca 2 × 0,9 m, mural '
          '1 × 0,9 m (o comprimento de uma gôndola), caixa 2,4 × 1 m. Gôndolas, murais e caixas continuam '
          'a esticar pelo canto ◢; os itens já desenhados ficam como estão.',
    ],
  ),
  (
    version: '0.110.1',
    items: [
      'Mapa da loja: ao lado do ↻ há um botão de grelha que põe paletes e '
          'ilhas a ocupar os quadrados todos, em vez do tamanho real, ao '
          'colocar ou ao mover (no computador, tecla S).',
    ],
  ),
  (
    version: '0.110.0',
    items: [
      'Mapa da loja: a ilha tem o tamanho de quatro paletes (2,4 × 1,6 m) e '
          'as gôndolas ficam por cima das meias paletes.',
    ],
  ),
  (
    version: '0.109.1',
    items: [
      'Mapa da loja: uma meia palete pode ficar dentro de uma gôndola ou '
          'meia gôndola, quando o planograma o pede.',
    ],
  ),
  (
    version: '0.109.0',
    items: [
      'Mapa da loja: as paletes têm o tamanho real (1,2 × 0,8 m) e há '
          'agora a meia palete (0,8 × 0,6 m). Não se aumentam: rodam e movem-se.',
    ],
  ),
  (
    version: '0.108.0',
    items: [
      'Mapa da loja: há agora a meia gôndola (1 m), para os corredores '
          'que não acabam numa gôndola inteira.',
    ],
  ),
  (
    version: '0.107.2',
    items: [
      'Mapa da loja: o botão ↻ sobre a planta roda o item a colocar ou a '
          'mover, mesmo a meio de o arrastar (toque nele com a outra mão). '
          'No computador também roda com a tecla R ou o botão direito do rato.',
    ],
  ),
  (
    version: '0.107.1',
    items: [
      'Mapa da loja: a gôndola passa a ter um só lado (50 cm, com as '
          'costas a traço grosso); duas costas com costas fazem um corredor. '
          'No computador, ao colocar, o item segue o rato e um clique pousa-o.',
    ],
  ),
  (
    version: '0.107.0',
    items: [
      'Mapa da loja novo: a planta desenha-se como a de um arquiteto, numa '
          'grelha de quadrados de 50 cm. Os chefes desenham as paredes e '
          'colocam gôndolas, topos, ilhas, arcas, murais, caixas, portas, '
          'colunas e paletes, que se movem, rodam e aumentam. As zonas do '
          'mapa antigo foram apagadas: é preciso desenhar a planta de novo.',
    ],
  ),
  (
    version: '0.105.0',
    items: [
      'Estatísticas: além de Semana e Mês, há agora Dia, para ver como '
          'correu um só dia. As setas mudam de dia.',
    ],
  ),
  (
    version: '0.104.0',
    items: [
      'Loja → Mapa da loja: a planta da loja com os planogramas feitos e por '
          'fazer, os expositores e as paletes e meias paletes de cada zona. '
          'Os chefes desenham a planta em "Editar planta"; todos marcam os '
          'planogramas e contam as paletes.',
    ],
  ),
  (
    version: '0.103.0',
    items: [
      'Loja → Dia da loja: o relatório do dia (vendas e quebra por secção) '
          'fica guardado como imagem para todos o lerem. Os chefes juntam a '
          'foto ou a imagem de cada dia.',
    ],
  ),
  (
    version: '0.102.1',
    items: [
      'Histórico renovado: menos separadores (as Listas 1.0 ficam juntas '
          'num só) e, em Tudo, um cartão por dia com os registos por hora. '
          'Os botões por cima filtram por tipo e tocar num registo abre o '
          'seu separador.',
    ],
  ),
  (
    version: '0.102.0',
    items: [
      'Diárias: a Reunião das 14h e a das 22h são agora tarefas. Marquem-nas '
          'com quem esteve presente. Os chefes mudam as horas em Definições → '
          'Horas das tarefas.',
      'Uma tarefa feita por muitas pessoas já não estraga o cartão: '
          'aparecem até três iniciais e "+N" para as outras.',
    ],
  ),
  (
    version: '0.101.1',
    items: [
      'No computador, a página inicial mostra as Listas 2.0 (Automáticas e '
          'Visível) ao lado das Diárias, em vez da Lista de Abertura.',
    ],
  ),
  (
    version: '0.101.0',
    items: [
      'Horas das tarefas: nova opção "Marcar como feitas por Alguém". '
          'Ligada, as tarefas que a app marca sozinha ficam feitas por '
          '"Alguém" em vez de alguém do horário. Fica desligada até um chefe '
          'a ligar.',
    ],
  ),
  (
    version: '0.100.1',
    items: [
      'Pessoas: a página de cada pessoa tem agora um botão para a remover '
          '(para as chefias).',
    ],
  ),
  (
    version: '0.100.0',
    items: [
      'Ao escolher quem fez uma tarefa, há agora "Alguém" no topo da lista, '
          'para quando não se sabe quem foi. Já não é preciso ter uma pessoa '
          'com esse nome em Pessoas.',
    ],
  ),
  (
    version: '0.99.0',
    items: [
      'Página inicial mais arrumada: Pessoas, Horários, Informações, '
          'Documentos e Estatísticas passam para o novo botão Loja.',
      'Em Loja estão também os Avisos, os Membros e, para as chefias, as '
          'Horas das tarefas.',
    ],
  ),
  (
    version: '0.98.0',
    items: [
      'Diárias: a Lista Visível e a Lista Automática passam a ser tarefas '
          'como as outras. Marcam-se sozinhas quando se envia um Visível ou '
          'uma Automática em Listas 2.0, ou à mão com ✓ ou ✗, sem números.',
      'Se ninguém as marcar, a app marca-as como as outras tarefas: a Lista '
          'Visível depois das 14h, a Lista Automática no fim do dia. Os itens '
          'picados do Visível ficam por preencher. Os chefes mudam as horas '
          'em Definições → Horas das tarefas.',
    ],
  ),
  (
    version: '0.97.11',
    items: [
      'Tarefas marcadas sozinhas: a app passa a sugerir só uma pessoa, à '
          'vez entre quem estava a trabalhar (quem fez essa tarefa menos '
          'vezes no último mês). Corrija em "Rever" se foi outra pessoa.',
    ],
  ),
  (
    version: '0.97.0',
    items: [
      'Estatísticas (para as chefias, na página inicial): como correu a '
          'semana ou o mês. Quantas vezes cada tarefa foi feita, pela app, '
          'não feita ou ficou sem registo, cada dia, as Validades, as Listas '
          '2.0, os camiões, os inventários e o que cada pessoa fez.',
      'O resumo envia-se por WhatsApp com o botão de partilhar.',
    ],
  ),
  (
    version: '0.96.0',
    items: [
      'Definições → Diagnóstico: mostra se este telemóvel está a '
          'sincronizar, o que falta enviar e se marca as tarefas sozinho. Se '
          'algo não chegar a outro telemóvel, partilhe-o com quem o ajuda.',
    ],
  ),
  (
    version: '0.95.0',
    items: [
      'Tarefas marcadas sozinhas: quando acaba a hora de uma tarefa e ninguém '
          'a marcou, a app marca-a como feita por quem estava a trabalhar no '
          'Livre Serviço, segundo o horário. Fica "Automática · por '
          'confirmar".',
      'Supervisores e chefes confirmam ou corrigem em "Rever" (quem fez, ou '
          'não foi feita). Na página inicial aparecem as que faltam '
          'confirmar.',
      'As tarefas com número podem ficar marcadas com o número por '
          'preencher, para preencher depois.',
      'Os chefes mudam a hora de cada tarefa em Definições → Horas das '
          'tarefas.',
    ],
  ),
  (
    version: '0.94.0',
    items: [
      'Validades: ao marcar a Manhã ou a Noite (feita ou não feita), diga '
          'quantos artigos ficaram por fazer. Somam-se sozinhos à seguinte: da '
          'Manhã para a Noite, da Noite para a Manhã do dia seguinte.',
    ],
  ),
  (
    version: '0.93.0',
    items: [
      'Documentos: um PDF de lado roda-se com o botão no topo. O telemóvel '
          'lembra-se da posição na próxima vez.',
    ],
  ),
  (
    version: '0.92.0',
    items: [
      'Horários: as folgas e o horário marcados no perfil da pessoa contam '
          'antes do Excel (férias e ausências do Excel continuam). Uma mudança '
          'feita no dia conta antes de tudo.',
      'Ao mudar um dia, "Só horas" marca a entrada e a saída mesmo sem código '
          '(por exemplo, ficou até às 18h).',
    ],
  ),
  (
    version: '0.91.0',
    items: [
      'Horários: o chefe de secção (ou acima) muda o dia de alguém na app, '
          'pelo código (baixa, chamado na folga, trocas). Os dias mudados têm '
          'um ponto laranja e, ao importar de novo o Excel, a app pergunta '
          'quais ficam.',
    ],
  ),
  (
    version: '0.90.0',
    items: [
      'Horários: o chefe de secção importa o Excel do mês e todos na loja veem '
          'quem trabalha em cada dia, na semana e no mês.',
      'No Início, veja os seus próximos dias. "A trabalhar agora" e as folgas '
          'em Pessoas seguem o horário importado.',
    ],
  ),
  (
    version: '0.89.0',
    items: [
      'No Início, a nuvem no topo mostra se está tudo enviado ou quantas '
          'alterações ainda faltam enviar (por exemplo, sem rede). Toque nela '
          'para ver quando sincronizou e para sincronizar agora.',
    ],
  ),
  (
    version: '0.88.1',
    items: [
      'Listas 2.0 → Automáticas: toque na secção na lista para escrever as '
          'contagens e enviar.',
    ],
  ),
  (
    version: '0.88.0',
    items: [
      'Erros e sugestões: no separador Todos, veja o que já foi enviado e o '
          'estado de cada um (Novo, Visto, Em curso, Resolvido ou Não será '
          'feito), sem o nome de quem enviou.',
    ],
  ),
  (
    version: '0.87.0',
    items: [
      'Inventários → Por fazer: o chefe de secção (ou acima) planeia os '
          'inventários, com data se quiser; quem os fizer toca em Feito e '
          'indica quem foi e o valor.',
    ],
  ),
  (
    version: '0.86.0',
    items: [
      'Listas 2.0 → Automáticas: além dos artigos da lista, pode indicar '
          'quantos ficaram por tratar e quantos estavam sem stock. Aparecem '
          'na mensagem de WhatsApp e no Histórico.',
    ],
  ),
  (
    version: '0.85.3',
    items: [
      'Erros e sugestões tem agora um botão no ecrã inicial.',
      'As Listas 1.0 (as listas antigas) passaram para Definições → Funções '
          'antigas.',
    ],
  ),
  (
    version: '0.85.1',
    items: [
      'Listas 2.0 → Automáticas: escolha a secção e escreva a contagem, sem '
          'ter de andar para baixo.',
      'Listas 2.0: os números escritos ficam guardados até serem enviados, '
          'mesmo que saia da aplicação a meio.',
    ],
  ),
  (
    version: '0.83.1',
    items: [
      'Validades: já não fecham a uma hora certa. Se a verificação foi feita '
          'e não se marcou a tempo, ainda se pode marcar até ao fim do dia.',
    ],
  ),
  (
    version: '0.83.0',
    items: [
      'Diárias: a Lista Visível marca-se sozinha quando se faz um Visível em '
          'Listas 2.0, e a Lista Automática mostra quantas automáticas já se '
          'enviaram hoje.',
    ],
  ),
  (
    version: '0.82.0',
    items: [
      'As Diárias já não incluem a Lista de Abertura, o Relatório, a Lista '
          'Visual nem a Lista Automática: as listas continuam em Listas 1.0 '
          'e no Histórico.',
    ],
  ),
  (
    version: '0.81.0',
    items: [
      'Listas 2.0 → Visível: depois de uma volta de Automáticas, percorra a '
          'loja, conte os itens picados e finalize: fica no Histórico, em '
          'Visível 2.0, e pode enviar por WhatsApp.',
    ],
  ),
  (
    version: '0.80.0',
    items: [
      'Listas 2.0 → Automáticas: Mercearia, Pet Food, Bebidas e os outros '
          'itens, cada um enviado sozinho quando estiver feito, como em '
          'Listas 1.0: o número, quem o fez e a mensagem por WhatsApp. Fica '
          'no Histórico, em Automáticas 2.0.',
    ],
  ),
  (
    version: '0.77.0',
    items: [
      'Reportar erro ou sugestão (em Definições): encontrou um erro ou tem '
          'uma ideia? Escreva ao administrador da aplicação. Só ele lê.',
    ],
  ),
  (
    version: '0.76.0',
    items: [
      'Novidades: depois de cada atualização aparece esta janela, uma vez, '
          'com o que mudou. Fica marcada como vista na sua conta, em todos '
          'os dispositivos.',
      'Documentos (no Início): PDFs para todas as lojas, abertos na app, '
          'também sem rede depois de abertos uma vez.',
      'As listas antigas (Abertura, Automáticas, Relatório, Visual) estão '
          'em Listas 1.0; as novas listas vão para Listas 2.0.',
      'Cada tarefa tem agora ✓ Feita e ✗ Não feita (com o motivo).',
    ],
  ),
];

/// The version before the popup existed: an install that already used the
/// app but never saw a popup counts as having seen up to this one.
const releaseNotesBaseline = '0.75.1';

/// Compares two `MAJOR.MINOR.PATCH` versions (a `+BUILD` is ignored; a
/// missing or unreadable part counts as 0).
int compareVersions(String a, String b) {
  List<int> parts(String v) => [
    for (final p in v.split('+').first.split('.')) int.tryParse(p) ?? 0,
  ];
  final pa = parts(a), pb = parts(b);
  for (var i = 0; i < 3; i++) {
    final x = i < pa.length ? pa[i] : 0, y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// The newer of [a] and [b]; null when both are.
String? newerVersion(String? a, String? b) {
  if (a == null) return b;
  if (b == null) return a;
  return compareVersions(a, b) >= 0 ? a : b;
}

/// The notes to show someone who last saw [seen] and now runs [current]:
/// those after [seen] up to [current], newest first. None when [seen] is
/// null (a first install: the tutorial is for that).
List<ReleaseNote> unseenReleaseNotes(
  String? seen,
  String current, {
  List<ReleaseNote> notes = releaseNotes,
}) {
  if (seen == null) return const [];
  return [
    for (final n in notes)
      if (compareVersions(n.version, seen) > 0 &&
          compareVersions(n.version, current) <= 0)
        n,
  ];
}
