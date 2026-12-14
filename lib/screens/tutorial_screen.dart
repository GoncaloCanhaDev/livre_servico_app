import 'package:flutter/material.dart';

import '../services/settings_service.dart';
import '../theme.dart';
import 'widgets/wide_layout.dart';

part 'tutorial/diagrams.dart';

/// One page of the tutorial: a sketch of the screen with numbered markers,
/// and the steps those numbers point to.
class TutorialStep {
  const TutorialStep({
    required this.icon,
    required this.title,
    required this.intro,
    required this.diagram,
    this.steps = const [],
    this.tip,
  });

  final IconData icon;
  final String title;
  final String intro;
  final Widget diagram;
  final List<String> steps;

  /// A closing hint, under the steps.
  final String? tip;
}

/// The tutorial, split by the area of the app each part shows. Each section
/// has a [TutorialSection.version]: raise it whenever that part of the app
/// (and so its pages here) changes, and Home offers it again to everyone
/// who saw an older version, as if they had never seen it. A new section
/// gets a new [TutorialSection.id] at version 1; never reuse or rename an id
/// (the seen versions are kept by id).
const tutorialSections = [
  TutorialSection(
    id: 'inicio',
    title: 'Início',
    version: 8,
    steps: [
      TutorialStep(
        icon: Icons.waving_hand_outlined,
        title: 'Bem-vindo',
        intro:
            'O Livre Serviço Companion junta o dia da loja num só sítio: o que há '
            'para fazer, quem está a trabalhar e o que já foi feito. Tudo o que '
            'regista conta para o dia de serviço, que vai das 5h às 5h do dia '
            'seguinte.',
        diagram: _DayDiagram(),
        steps: [
          'O ecrã inicial resume o dia; cada botão abre uma área da loja.',
          'Ao concluir alguma coisa, escolha quem a fez: fica registado para '
              'toda a equipa.',
          'Muitas ações abrem o WhatsApp com a mensagem já escrita: só tem de '
              'a enviar ao grupo.',
          'Às 5h começa um dia novo: as listas e as tarefas diárias voltam a '
              'abrir.',
        ],
      ),
      TutorialStep(
        icon: Icons.home_outlined,
        title: 'O ecrã inicial',
        intro: 'É o ponto de partida. De cima para baixo:',
        diagram: _HomeDiagram(),
        steps: [
          'Avisos: os que recebeu e os que enviou.',
          'Definições: conta, tutorial, aparência e as funções antigas '
              '(Listas 1.0).',
          'Cartões que pedem atenção: avisos novos, pedidos de atualização do '
              'perfil, pedidos para entrar na loja, etiquetas por fazer; e os '
              'seus próximos dias no horário.',
          'O cartão Hoje, com o resumo do dia.',
          'Os botões do trabalho do dia: Camiões, Reposição, Listas 2.0, '
              'Inventários, Etiquetas, Tarefas, Pedidos e Histórico; Loja, com Pessoas, Horários, '
              'Informações, Documentos, Avisos, Membros e (para as chefias) '
              'Estatísticas e Horas das tarefas; e Erros e sugestões (para '
              'escrever ao administrador e ver o estado de todos os que foram '
              'enviados).',
        ],
      ),
      TutorialStep(
        icon: Icons.today_outlined,
        title: 'O cartão Hoje',
        intro:
            'Num relance, o estado do dia. Toque numa linha para abrir o que ela '
            'resume.',
        diagram: _TodayDiagram(),
        steps: [
          'A trabalhar agora: quem está no turno neste momento, e quantos '
              'trabalham hoje de dia e de noite.',
          'Por fazer: as tarefas diárias que faltam. Toque para abrir as '
              'Tarefas.',
          'Aniversários de hoje e dos próximos dias.',
          'Pedidos atrasados e os camiões já recebidos hoje.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'tarefas',
    title: 'Tarefas',
    version: 8,
    steps: [
      TutorialStep(
        icon: Icons.task_alt,
        title: 'Marcar uma tarefa',
        intro:
            'Em Tarefas estão as Diárias, as Semanais e as Personalizadas. '
            'Todas se marcam da mesma maneira:',
        diagram: _TaskDiagram(),
        steps: [
          'Abra Tarefas e escolha o separador (Diárias, Semanais ou '
              'Personalizadas).',
          'Cada tarefa tem dois marcadores: ✓ se foi feita, ✗ se não foi. '
              'Só se marca um.',
          'Em "Quem concluiu?", escolha uma ou mais pessoas. Se foi feita '
              'noutro dia, mude o dia.',
          'Confirme: a tarefa fica marcada com os nomes e já não se desmarca '
              'nesse dia.',
          'O WhatsApp abre com a mensagem: envie-a ao grupo.',
          'Com ✗, escolha quem marca e escreva o motivo: a tarefa fica como '
              '"Não feita" com o motivo, e a mensagem diz porquê.',
        ],
        tip:
            'A Verificação de Validades tem duas janelas: Manhã (5h–14h) e '
            'Noite (19h–5h). Antes de abrir não se marca; depois da janela '
            'ainda se marca até ao fim do dia. Ao marcá-la, diga quantos '
            'artigos ficaram por fazer: somam-se à janela seguinte (da Manhã '
            'para a Noite, da Noite para a Manhã do dia seguinte). Em '
            'Personalizadas, o + cria uma tarefa nova (diária, semanal ou '
            'pontual). A Lista Visível e a Lista Automática marcam-se '
            'sozinhas com um Visível ou uma Automática de Listas 2.0, ou à '
            'mão, sem números. A Reunião das 14h e a das 22h são duas '
            'Diárias: marque-as com quem esteve presente.',
      ),
      TutorialStep(
        icon: Icons.auto_mode,
        title: 'Tarefas marcadas sozinhas',
        intro:
            'Cada tarefa tem uma hora para ser feita. Quando essa hora acaba '
            'e ninguém a marcou, a aplicação marca-a como feita por quem '
            'estava a trabalhar no Livre Serviço, segundo o horário.',
        diagram: _AutoMarkDiagram(),
        steps: [
          'A tarefa fica feita com esses nomes e a nota "Automática · por '
              'confirmar".',
          'Supervisores e chefes tocam em "Rever": confirmam, mudam quem '
              'fez ou marcam como não feita. Na página inicial, "Tarefas '
              'automáticas por confirmar" mostra todas da última semana.',
          'Se a tarefa tem um número, fica "Número por preencher": qualquer '
              'pessoa o preenche depois. Também se pode marcar à mão com o '
              'número vazio. Na Lista Visível, o número são os itens picados '
              'e fica como um Visível no Histórico.',
          'Os chefes mudam as horas de cada tarefa, ou desligam a marcação '
              'automática, em Definições → Horas das tarefas. Aí também '
              'escolhem "Marcar como feitas por Alguém": a app deixa de olhar '
              'ao horário e marca-as por "Alguém".',
        ],
        tip:
            'Marcar à mão continua a funcionar a qualquer hora, dentro ou '
            'fora da hora da tarefa, e ganha sempre. Se ninguém do Livre '
            'Serviço estava a trabalhar, a tarefa não é marcada (a não ser '
            'com "Alguém").',
      ),
    ],
  ),
  TutorialSection(
    id: 'listas2',
    title: 'Listas 2.0',
    version: 7,
    steps: [
      TutorialStep(
        icon: Icons.checklist,
        title: 'Listas 2.0: Automáticas',
        intro:
            'Primeiro, uma automática de cada item; depois, um Visível; depois, '
            'automáticas o dia todo. Cada item é enviado sozinho quando '
            'estiver feito, como em Listas 1.0.',
        diagram: _Listas2Diagram(),
        steps: [
          'As secções: Automáticas e Visível. As listas antigas continuam em '
              'Definições → Funções antigas → Listas 1.0.',
          'Toque na secção. O número que já tem aparece ao lado do nome e '
              'fica guardado até ser enviado, mesmo que saia da aplicação.',
          'Na janela que abre, escreva os artigos da lista e, se houver, '
              'quantos ficaram por tratar e quantos estavam sem stock. Diga '
              'se houve acertos de stock (Sim ou Não) e, se houve, o valor em '
              'euros da quebra, do benefício ou dos dois (o total é o '
              'benefício menos a quebra). '
              'Toque em Enviar: escolha '
              'quem o fez (e o dia, se foi noutro) e envie a mensagem por '
              'WhatsApp. Fica no Histórico (Automáticas 2.0) e os campos '
              'voltam a ficar vazios.',
        ],
        tip:
            'No Histórico, deslize uma linha para a reenviar por WhatsApp ou '
            'apagar.',
      ),
      TutorialStep(
        icon: Icons.visibility_outlined,
        title: 'Listas 2.0: Visível',
        intro:
            'Uma vez por dia, depois de uma volta de Automáticas: percorra a '
            'loja, pique os produtos à mão e conte-os.',
        diagram: _Visivel2Diagram(),
        steps: [
          'Escreva quantos itens picou. Se for interrompido, o número fica '
              'guardado até finalizar.',
          'Finalizar: escolha quem o fez, guarde e envie por WhatsApp. O '
              'campo volta a ficar vazio.',
          'O total de hoje e cada Visível feito, com a hora e quem. Fica no '
              'Histórico, em Visível 2.0.',
        ],
        tip:
            'Nada fica bloqueado: se for preciso, pode fazer mais do que um '
            'por dia.',
      ),
    ],
  ),
  TutorialSection(
    id: 'listas',
    title: 'Listas 1.0',
    version: 4,
    steps: [
      TutorialStep(
        icon: Icons.checklist,
        title: 'Abertura e Automáticas',
        intro:
            'Em Listas 1.0, a Abertura e as Automáticas enviam-se por secção: '
            'Congelados, OPLS e Não Perecíveis.',
        diagram: _AberturaDiagram(),
        steps: [
          'Abra Definições → Funções antigas → Listas 1.0 → Abertura.',
          'Escreva o número de cada secção.',
          'Quando uma secção estiver feita, toque na seta de enviar ao lado '
              'dela.',
          'Escolha quem a fez e envie a mensagem no WhatsApp.',
          'Com as três secções enviadas, a lista fica finalizada. A próxima '
              'abre às 5h.',
        ],
        tip:
            'As Automáticas funcionam da mesma forma: cada envio guarda essa '
            'secção e limpa o campo para a seguinte.',
      ),
      TutorialStep(
        icon: Icons.insights_outlined,
        title: 'Relatório e Lista Visual',
        intro:
            'Os outros dois separadores de Listas 1.0 fecham-se com '
            '"Finalizar".',
        diagram: _ReportDiagram(),
        steps: [
          'Relatório Dia Anterior: preencha os valores (dias sem vendas, '
              'regularizações, massiva, repetidos).',
          'Toque em Finalizar e escolha por quem. O relatório fica bloqueado; '
              'abre um novo às 5h.',
          'Visual: escreva os itens picados, a quebra e o benefício e toque em '
              'Finalizar.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'camioes',
    title: 'Camiões',
    version: 1,
    steps: [
      TutorialStep(
        icon: Icons.local_shipping,
        title: 'Receber um camião',
        intro:
            'Em Camiões regista-se cada receção, enquanto o camião descarrega.',
        diagram: _TruckDiagram(),
        steps: [
          'Abra Camiões.',
          'Escolha o tipo de camião (Perecíveis ou Não Perecíveis) e confirme a '
              'hora de chegada.',
          'Em Paletes, toque em Adicionar, escolha os departamentos e escreva o '
              'total de cada um (e as mistas).',
          'Em Expositores, adicione os que vieram, com o conteúdo e a '
              'quantidade.',
          'Em Vasilhame a Enviar, toque em Selecionar e escolha o que vai de '
              'volta.',
          'Preencha a matrícula, o fornecedor e, se houve, os problemas na '
              'receção.',
          'Toque em Guardar, escolha quem recebeu e envie a mensagem.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'inventarios',
    title: 'Inventários e Pedidos',
    version: 2,
    steps: [
      TutorialStep(
        icon: Icons.assignment,
        title: 'Inventários e Pedidos',
        intro: 'Dois registos rápidos, cada um com o seu botão "Novo".',
        diagram: _InventoryDiagram(),
        steps: [
          'Inventários → Novo: escreva o nome e o código e toque em Continuar.',
          'Escolha quem faz o inventário, escreva o valor final (pode ser '
              'negativo, ex.: -12,50) e toque em Enviar.',
          'Pedidos → Novo: escreva o número do pedido e, se souber, o fornecedor '
              'e a data prevista de chegada; toque em Criar pedido.',
          'Quando a mercadoria chegar, abra o pedido e toque em Finalizar. Se a '
              'data passar, aparece como atrasado no cartão Hoje.',
        ],
      ),
      TutorialStep(
        icon: Icons.pending_actions,
        title: 'Inventários por fazer',
        intro:
            'O chefe de secção (ou acima) planeia os inventários; quem os '
            'fizer marca-os como feitos.',
        diagram: _InventoryToDoDiagram(),
        steps: [
          'Inventários → Por fazer → Planear inventário: nome, código e, se '
              'quiser, a data até quando deve ser feito.',
          'Cada um fica na lista até ser feito; se a data passar, aparece '
              'como atrasado.',
          'Toque em Feito: escolha quem o fez e escreva o valor final. Passa '
              'para Feitos e para o Histórico.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'reposicao',
    title: 'Reposição',
    version: 1,
    steps: [
      TutorialStep(
        icon: Icons.shelves,
        title: 'Reposição',
        intro:
            'Quem repôs o quê: paletes, meias paletes e carrinhos de cada '
            'departamento.',
        diagram: _ReposicaoDiagram(),
        steps: [
          'Reposição → Registar: escolha o departamento e quantas paletes, '
              'meias paletes e carrinhos; toque em Continuar e escolha quem '
              'repôs.',
          'Hoje mostra o total de cada departamento, ao lado das paletes que '
              'os camiões trouxeram, e o de cada pessoa.',
          'Toque num registo para o corrigir ou remover. Dias anteriores '
              'mostra os últimos 30 dias.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'etiquetas',
    title: 'Etiquetas',
    version: 1,
    steps: [
      TutorialStep(
        icon: Icons.sell_outlined,
        title: 'Etiquetas por fazer',
        intro:
            'Um lembrete das etiquetas a fazer: leia o código de barras do '
            'artigo e diga quantas são precisas.',
        diagram: _EtiquetasDiagram(),
        steps: [
          'Etiquetas → Adicionar: a câmara abre; aponte para o código de '
              'barras (ou feche-a e escreva o código).',
          'Diga quantas etiquetas normais e quantas de promoção são precisas '
              'e toque em Guardar. O mesmo artigo outra vez soma às que já '
              'estavam.',
          'Depois de as fazer, toque em Feita (ou em Todas feitas). Enquanto '
              'houver etiquetas por fazer, o Início mostra quantas.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'horarios',
    title: 'Horários',
    version: 3,
    steps: [
      TutorialStep(
        icon: Icons.calendar_month,
        title: 'Horários',
        intro:
            'O horário do mês, importado do Excel: quem trabalha em cada dia, '
            'de que horas a que horas, e quem está de folga ou fora. Toda a '
            'loja o vê.',
        diagram: _HorariosDiagram(),
        steps: [
          'Dia, Semana e Mês: quem trabalha num dia (com Hoje e Amanhã), na '
              'semana de segunda a domingo, e o mês inteiro, como no Excel.',
          'As cores dizem o turno: abertura, intermédio, fecho e noite; a '
              'laranja, férias ou ausência.',
          'Quem está de folga ou fora aparece no fim do dia, com o motivo.',
          'O chefe de secção (ou acima) importa o Excel do mês aqui. A app lê a '
              'folha Plano e as horas de cada código, e pergunta quem é quem '
              'quando um nome não bate certo.',
        ],
        tip:
            'No Início, o cartão "Os meus próximos dias" mostra os seus próximos '
            'sete dias. "A trabalhar agora" e as folgas em Pessoas seguem o '
            'horário importado.',
      ),
      TutorialStep(
        icon: Icons.edit_calendar_outlined,
        title: 'Mudar um dia',
        intro:
            'Quando o dia não corre como no Excel (alguém de baixa, alguém '
            'chamado na folga, uma troca), o chefe de secção (ou acima) muda-o '
            'aqui. O Excel não é alterado.',
        diagram: _HorarioEditDiagram(),
        steps: [
          'Toque no dia da pessoa (em Dia, Semana ou Mês) e escolha o código: '
              'os turnos do mês, FO, F, A (baixa, por agora) ou LP. Um código '
              'novo pede a entrada e a saída; "Só horas" marca um turno sem '
              'código (ficou até às 18h, por exemplo).',
          '"Trocar com…" troca o dia de duas pessoas de uma vez.',
          'Os dias mudados têm um ponto laranja; tocar mostra quem mudou, '
              'quando e o que dizia o ficheiro. "Repor o do ficheiro" desfaz.',
          'Ao importar outra vez o mesmo mês, a app mostra as alterações que '
              'o ficheiro contradiz e pergunta, uma a uma, se ficam.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'pessoas',
    title: 'Pessoas',
    version: 2,
    steps: [
      TutorialStep(
        icon: Icons.people,
        title: 'Pessoas',
        intro:
            'A equipa da loja, por secção e por turno. Quem não trabalha hoje '
            'aparece no fim da sua secção.',
        diagram: _PeopleDiagram(),
        steps: [
          'Procure por nome, equipa ou número de colaborador.',
          'As etiquetas dizem a função, se é novo na empresa, se faz anos, e '
              'porque está fora (folga, férias…).',
          'Toque numa pessoa para ver os detalhes, o horário, as folgas e o '
              'que fez no histórico.',
          'As chefias adicionam pessoas com o +. Para editar ou remover, '
              'abra a pessoa e use os botões no topo (ou toque sem largar '
              'nela, na lista).',
        ],
        tip:
            'Cada um preenche o seu perfil (nome, foto, aniversário). As folgas, '
            'as ausências e a função são das chefias.',
      ),
    ],
  ),
  TutorialSection(
    id: 'informacoes',
    title: 'Informações',
    version: 2,
    steps: [
      TutorialStep(
        icon: Icons.info_outline,
        title: 'Informações',
        intro: 'O que é preciso saber da loja, sempre à mão.',
        diagram: _InfoDiagram(),
        steps: [
          'Informações da Loja: os dados da loja.',
          'Protocolos e Ações de Suporte (Avarias, Reclamações): como fazer, '
              'com fotos se for preciso.',
          'Contactos Úteis, por grupo: toque em ligar, WhatsApp ou email.',
          'Toque sem largar numa entrada para a editar, afixar no topo, '
              'partilhar ou apagar.',
          'Fornecedores: a lista dos fornecedores com os seus códigos. '
              'Procure pelo nome ou pelo código e toque no ícone ao lado para '
              'copiar o código.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'documentos',
    title: 'Documentos',
    version: 3,
    steps: [
      TutorialStep(
        icon: Icons.description_outlined,
        title: 'Documentos',
        intro:
            'Os documentos em PDF da empresa, iguais em todas as lojas, para '
            'ler na aplicação.',
        diagram: _DocumentsDiagram(),
        steps: [
          'Toque num documento para o abrir. Deslize para mudar de página e '
              'afaste dois dedos para aumentar.',
          'Um documento que já abriu fica guardado no telemóvel e abre mesmo '
              'sem internet.',
        ],
        tip:
            'Se um documento aparecer de lado, o botão de rodar no topo vira '
            'as páginas; o telemóvel lembra-se da posição. Os documentos são '
            'mantidos pelo administrador da aplicação: aparecem depois de '
            'entrar numa loja.',
      ),
      TutorialStep(
        icon: Icons.table_chart_outlined,
        title: 'Dia da loja',
        intro:
            'O relatório do dia (vendas e quebra por secção), guardado como '
            'imagem para todos o lerem. Está em Loja → Dia da loja.',
        diagram: _DiaLojaDiagram(),
        steps: [
          'Os chefes tocam em Adicionar, tiram uma foto ou escolhem as '
              'imagens e dizem de que dia é o relatório.',
          'Toque num dia para abrir a imagem: afaste dois dedos para '
              'aumentar e deslize se houver mais do que uma.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'mapa',
    title: 'Mapa da loja',
    version: 10,
    steps: [
      TutorialStep(
        icon: Icons.map_outlined,
        title: 'Mapa da loja',
        intro:
            'A planta da loja, em Loja → Mapa da loja, desenhada como a de um '
            'arquiteto: paredes, gôndolas (inteiras ou meias), topos, ilhas '
            '(também pequenas), arcas, murais e '
            'topos refrigerados, '
            'caixas, portas, colunas, paletes, meias paletes e expositores '
            '(0,5 × 0,5 m), numa grelha de quadrados de 50 cm.',
        diagram: _MapaDiagram(),
        steps: [
          'Os chefes desenham em ✎ Editar planta, com as ferramentas de '
              'cima: Parede (arraste ao longo das linhas), Colocar (escolha '
              'um item em baixo e toque ou arraste até ao sítio), Mover '
              '(arraste o item, ou o canto ◢ para o aumentar; Rodar vira-o) e '
              'Apagar. Ao colocar, uma seta mostra a frente do item; uma '
              'palete posta à frente de uma gôndola (2 m) ou meia gôndola '
              '(1 m) fica a meio da frente dela, metade por baixo, ao centro; '
              'as meias paletes também, uma em cada metade da gôndola (cabem '
              'duas). Com '
              'Mover ou Apagar, arraste uma caixa num sítio vazio para '
              'escolher ou apagar vários itens de uma vez. Desfazer anula o '
              'último passo.',
          'Toque numa gôndola para abrir a página dela do planograma, o PDF '
              'inteiro, marcar a parte dela como feita e ver as notas; numa '
              'palete para ver o que tem. Os outros itens abrem tudo: '
              'planogramas, expositores, paletes.',
          'As cores dizem como está cada item: laranja com planogramas por '
              'fazer, verde com tudo feito. Por baixo ficam os totais.',
        ],
        tip:
            'Arraste com um dedo para andar pela planta (no computador, com '
            'o botão do meio do rato, em qualquer ferramenta) e afaste dois '
            'dedos para a aumentar; ⛶ mostra a planta toda e o botão de lista mostra '
            'os itens um por baixo do outro.',
      ),
      TutorialStep(
        icon: Icons.description_outlined,
        title: 'Planogramas em PDF',
        intro:
            'Os planogramas da loja em PDF, no botão Planogramas do Mapa da '
            'loja: primeiro umas páginas de detalhes, depois uma página por '
            'gôndola (às vezes duas).',
        diagram: _PlanogramasDiagram(),
        steps: [
          'Os chefes carregam o PDF em Novo planograma e dizem em que página '
              'começam as gôndolas.',
          'No mapa, toquem nas gôndolas pela ordem do planograma: a '
              'primeira fica com essa página, a seguinte com a próxima. '
              'Tocar outra vez tira-a; em baixo, toque numa gôndola para '
              'mudar quantas páginas tem.',
          'Quem procura um artigo toca na gôndola no mapa e abre só a '
              'página dessa gôndola (PDF inteiro mostra tudo).',
          'Marque o planograma como Feito, ou Parcialmente feito, gôndola a '
              'gôndola. Quando muda, Substituir PDF mantém as gôndolas e volta '
              'a pô-lo por fazer.',
        ],
        tip:
            'Um planograma cujas páginas não batem certo com as gôndolas fica '
            '"Precisa de revisão": abra-o e use Editar gôndolas.',
      ),
    ],
  ),
  TutorialSection(
    id: 'historico',
    title: 'Histórico',
    version: 2,
    steps: [
      TutorialStep(
        icon: Icons.history,
        title: 'Histórico',
        intro: 'Tudo o que foi registado, de todos os dias.',
        diagram: _HistoricoDiagram(),
        steps: [
          'Escolha o separador: Tudo, ou só Tarefas, Automáticas, Visível, '
              'Camiões, Inventários ou Pedidos. As Listas 1.0 têm um '
              'separador só delas, quando existem.',
          'Escreva na pesquisa um nome, um departamento ou um número para '
              'filtrar. Em Tudo, os botões por cima escolhem um tipo de '
              'registo.',
          'Em Tudo, cada dia é um cartão com os registos por hora: toque '
              'num para abrir o seu separador.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'estatisticas',
    title: 'Estatísticas',
    version: 2,
    steps: [
      TutorialStep(
        icon: Icons.insights,
        title: 'Estatísticas',
        intro:
            'Para as chefias: como correu a semana ou o mês, a partir do que '
            'já fica registado.',
        diagram: _StatsDiagram(),
        steps: [
          'Escolha Dia, Semana ou Mês e mude de período com as setas.',
          'Em Tarefas vê, para cada uma, quantas vezes foi feita das que '
              'devia: à mão, pela app, não feita ou sem registo.',
          'Mais abaixo: cada dia, as Validades, as Listas 2.0, os camiões, '
              'os inventários, os pedidos e o que cada pessoa fez.',
          'Toque em partilhar para enviar o resumo por WhatsApp.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'avisos',
    title: 'Avisos',
    version: 1,
    steps: [
      TutorialStep(
        icon: Icons.campaign_outlined,
        title: 'Avisos',
        intro:
            'Mensagens curtas dentro da aplicação, das chefias para a equipa.',
        diagram: _AvisosDiagram(),
        steps: [
          'Os avisos novos aparecem no topo do ecrã inicial.',
          'Depois de ler, toque em Visto: quem o enviou fica a saber.',
          'No ícone do megafone, no ecrã inicial, estão os Recebidos (e, para quem envia avisos, os '
              'Enviados, com quem já viu).',
          'Para enviar (a partir de Segunda Linha): Novo aviso, escreva o texto, '
              'escolha as equipas ou as pessoas e toque em Enviar.',
        ],
      ),
    ],
  ),
  TutorialSection(
    id: 'conta',
    title: 'Conta e sincronização',
    version: 1,
    steps: [
      TutorialStep(
        icon: Icons.cloud_sync,
        title: 'Conta e sincronização',
        intro:
            'Com uma conta, os dados passam sozinhos entre os telemóveis da '
            'equipa. Sem rede, a aplicação continua a funcionar e envia tudo '
            'quando a ligação voltar.',
        diagram: _AccountDiagram(),
        steps: [
          'Em Definições → Conta e Sincronização, toque em Criar conta (email e '
              'palavra-passe) e confirme o email.',
          'Toque em Entrar com código e escreva o código da loja, que a gerência '
              'lhe dá.',
          'Em "Quem é você?", escolha o seu nome (ou "Não estou na lista").',
          'Espere pela aprovação de uma chefia: assim que for aprovado, a loja '
              'abre sozinha.',
          'Complete o seu perfil. A partir daí, tudo sincroniza.',
        ],
        tip: 'Pode rever este tutorial em Definições → Tutorial.',
      ),
    ],
  ),
];

/// Every page of the tutorial, in order.
final tutorialSteps = [for (final s in tutorialSections) ...s.steps];

/// The sections new to this person or changed since they last saw them.
List<TutorialSection> pendingTutorialSections() => [
  for (final s in tutorialSections)
    if (SettingsService.instance.tutorialSeenVersion(s.id) < s.version) s,
];

/// A part of the tutorial: the pages about one area of the app.
class TutorialSection {
  const TutorialSection({
    required this.id,
    required this.title,
    required this.version,
    required this.steps,
  });

  /// Kept with the version seen; never changes.
  final String id;
  final String title;
  final int version;
  final List<TutorialStep> steps;
}

/// A few pages showing how the app works, swiped or stepped through with the
/// buttons: the pages of [sections] (all of them by default). Finishing or
/// skipping it marks those sections seen, so [TutorialCard] stops offering
/// them.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, this.sections = tutorialSections});

  final List<TutorialSection> sections;

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _pages = PageController();
  int _page = 0;

  late final _steps = [for (final s in widget.sections) ...s.steps];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) => _pages.animateToPage(
    page,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  void _finish() {
    markTutorialSeen(widget.sections);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final last = _page == _steps.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tutorial'),
        actions: [
          if (!last)
            TextButton(
              onPressed: _finish,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Saltar'),
            ),
        ],
      ),
      body: ReadableWidth(
        child: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(
                value: (_page + 1) / _steps.length,
                minHeight: 3,
                backgroundColor: context.hairline,
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (p) => setState(() => _page = p),
                  children: [for (final s in _steps) _StepPage(s)],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _page > 0
                            ? TextButton(
                                onPressed: () => _goTo(_page - 1),
                                child: const Text('Anterior'),
                              )
                            : null,
                      ),
                    ),
                    Text(
                      '${_page + 1} de ${_steps.length}',
                      style: TextStyle(color: context.muted),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: last ? _finish : () => _goTo(_page + 1),
                          child: Text(last ? 'Concluir' : 'Seguinte'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  const _StepPage(this.step);

  final TutorialStep step;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(step.icon, size: 28, color: context.colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(step.intro, style: const TextStyle(fontSize: 15, height: 1.4)),
          const SizedBox(height: 16),
          Center(child: step.diagram),
          const SizedBox(height: 16),
          for (final (i, text) in step.steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Marker(i + 1, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(fontSize: 15, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          if (step.tip case final tip?)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.tint(Colors.amber),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, color: context.warningText),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(tip, style: const TextStyle(height: 1.35)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Marks [sections] seen at their current version.
Future<void> markTutorialSeen(Iterable<TutorialSection> sections) =>
    SettingsService.instance.setTutorialSeen({
      for (final s in sections) s.id: s.version,
    });

/// On Home while a section of the tutorial is new to this person or changed
/// since they saw it: the whole tutorial the first time ("Primeira vez na
/// aplicação?"), afterwards only the changed sections ("Novidades").
/// Closing it marks them seen.
class TutorialCard extends StatelessWidget {
  const TutorialCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SettingsService.instance,
      builder: (context, _) {
        final pending = pendingTutorialSections();
        if (pending.isEmpty) return const SizedBox.shrink();
        final firstTime = tutorialSections.every(
          (s) => SettingsService.instance.tutorialSeenVersion(s.id) == 0,
        );
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: context.tint(Colors.blue),
          child: ListTile(
            leading: Icon(
              firstTime ? Icons.school_outlined : Icons.new_releases_outlined,
            ),
            title: Text(
              firstTime ? 'Primeira vez na aplicação?' : 'Novidades',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              firstTime
                  ? 'Veja como funciona, passo a passo.'
                  : 'Mudou: ${pending.map((s) => s.title).join(', ')}. '
                        'Veja o que há de novo.',
            ),
            trailing: IconButton(
              tooltip: 'Fechar',
              icon: const Icon(Icons.close),
              onPressed: () => markTutorialSeen(pending),
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TutorialScreen(sections: pending),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Definições → Tutorial and the side menu's Tutorial: the whole tutorial,
/// or one section, marked "Novo" while new or changed for this person.
class TutorialIndexScreen extends StatelessWidget {
  const TutorialIndexScreen({super.key});

  void _open(BuildContext context, List<TutorialSection> sections) =>
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TutorialScreen(sections: sections)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tutorial')),
      body: SafeArea(
        child: ReadableWidth(
          child: ListenableBuilder(
            listenable: SettingsService.instance,
            builder: (context, _) {
              final pending = pendingTutorialSections().toSet();
              return ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: const Text(
                      'Ver tudo',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('${tutorialSteps.length} páginas'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(context, tutorialSections),
                  ),
                  const Divider(),
                  for (final s in tutorialSections)
                    ListTile(
                      leading: Icon(s.steps.first.icon),
                      title: Text(s.title),
                      subtitle: Text(
                        s.steps.map((step) => step.title).join(' · '),
                      ),
                      trailing: pending.contains(s)
                          ? const _NewBadge()
                          : const Icon(Icons.chevron_right),
                      onTap: () => _open(context, [s]),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: context.colors.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        'Novo',
        style: TextStyle(
          color: context.colors.onPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
