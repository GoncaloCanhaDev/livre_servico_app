# Changelog

All notable changes to Livre Serviço Companion. Every commit is a version,
`MAJOR.MINOR.PATCH+BUILD` (see "Versioning" in `CLAUDE.md`), tagged `vMAJOR.MINOR.PATCH` in git.

History was renumbered on 2026-10-07 so that every commit has its own version; the old
v0.2.0–v0.4.0 release tags no longer exist (old 0.4.0 is now 0.27.1). Entries up to 0.27.0 were
written from the commit history.

## [0.125.4] — 2026-12-14

### Changed

- Tutorial: the Início section (version 8) lists Reposição and Etiquetas among Home's buttons and the etiquetas card among the cards, and its Home sketch shows the two buttons.
- Política de Privacidade (version 2026-12-14): the work records name reposição (with how much each person restocked, seen by the whole store, like the other records) and etiquetas; a new paragraph says the camera reads barcodes on the device and keeps only the code, never the image.
- The website's presentation page lists Reposição and Etiquetas among the features.

## [0.125.3] — 2026-12-14

### Changed

- On a computer's width, Pedidos, Inventários (Feitos) and Pessoas lay out only the rows on screen: their columns come from `gridRowWidgets` (`widgets/wide_layout.dart`, `GridRows`' rows as a list) inside a lazy `ListView`, instead of `GridRows` laying out every row (each an `IntrinsicHeight`) at once. Measured in a profile build with a year of data: opening Pedidos went from a 225 ms frame to 17–23 ms, Pessoas from 26 ms to 18 ms.

## [0.125.2] — 2026-12-14

### Changed

- Histórico search: `dateWords` formats each day once with one shared `DateFormat` (it built a new one per row: 73 ms → 1 ms for 5 000 rows); `_searched` folds the query once per search and keeps each row's folded text (`_foldedText`, an `Expando`), so typing more letters only tests the rows again. With a year of data, a keystroke went from 80–130 ms to 27–68 ms, most of it now redrawing the list.
- Histórico's Tudo reads the database's shared copies (`allReadOnly`, which takes `includeDeleted` now) instead of building every row anew (reads 22 ms → 5 ms), and lets a frame through between kinds while it loads.

## [0.125.1] — 2026-12-14

### Changed

- Estatísticas: the lookups over the whole history (Diárias by day, the days with Listas 2.0 sends, the first day or week each task was marked, Semanais by week, custom task entries) are built once per load (`_StatsIndex`, kept on `StatsInput`) instead of on every `computeStats`. With a year of data, changing the period went from 34–52 ms to under 2 ms, and opening the page from about 52 ms to 16 ms.

### Fixed

- Estatísticas: the Validades and Listas 2.0 rows no longer overflow on a phone once the numbers grow (the value wraps).

## [0.125.0] — 2026-12-14

### Added

- Reposição (Home button, after Camiões): who restocked what. Registar asks for the departamento (the Camiões list, `truckDepartments`), how many paletes, meias paletes and carrinhos and an optional note, then who did it (`pickPeople`, one or more). Hoje shows the totals per departamento beside the paletes that day's camiões brought (`palletsArrivedByDepartment`), the totals per person (everyone on a record is credited with all of it) and each record, which opens to correct or remove it; Dias anteriores shows the last 30 days, a card per service day. New synced collection `Reposicao` (`lib/models/reposicao.dart`, `ReposicaoService`).
- Tutorial: new section Reposição; the demo has example records.

### Changed

- The − / + count row is now a shared widget (`widgets/counter_row.dart`), used by Etiquetas and Reposição.

## [0.124.0] — 2026-12-14

### Added

- Etiquetas (Home button, after Inventários): reminders of shelf labels to make. Adicionar opens the camera (`BarcodeScanScreen`, `mobile_scanner`; EAN-13/8, UPC-A/E, Code 128, ITF-14) and then the form: the artigo's code (typed when there's no camera or it's closed), how many normal and how many promoção labels, and an optional note. Adding a code already por fazer adds to its counts. Each one is marked Feita (or all at once with Todas feitas, or put back with undo); Feitas keeps the last 30 days. Who added and made them is kept by name. New synced collection `Etiqueta` (`lib/models/etiqueta.dart`, `EtiquetaService`).
- Home's `EtiquetasCard` says how many artigos have labels por fazer, while any do.
- Tutorial: new section Etiquetas; the demo has example etiquetas.

### Changed

- Android now declares the CAMERA permission (from `mobile_scanner`): `image_picker` asks for it the first time a photo is taken with the camera. In the browser the scanner uses only the browser's own `BarcodeDetector` (Chrome on Android, Safari 17+), never a library from a CDN; without it, codes are typed.

## [0.123.6] — 2026-12-13

### Changed

- Startup: `LocalDb` no longer reads every row before the first screen. It asks SQLite only how many rows each collection has (and how many are pending, for the sync status and Diagnóstico); each collection reads its rows the first time it is used, and `preload` the rest after the first frame.
- Sync: rows from the server are matched to local ones through an index by key (`_keyIndex`), kept up to date on writes, instead of decoding every row of the collection on each pull; the rows to push are found from the stored `synced` flag without building them; each saved row is encoded to JSON once instead of three times (`_encode` keeps its text for `_write`). The server's clock is measured at the first sync and then every 10 minutes, not on every sync.
- Tarefas marcadas sozinhas: a run (every minute) reads the people and the rotation credits only once a task is due to be marked, instead of on every run.
- Mapa da loja: panning and zooming only repaint the plan (the painter listens to `_viewTick`) instead of rebuilding the whole screen, bars, palette and totals, on every frame.
- Estatísticas recounts once per burst of saves or a sync (`Reloader`) instead of once per save.

## [0.123.5] — 2026-12-13

### Changed

- Mapa da loja: panning and zooming draw less. Only the items on screen (with a margin) are painted; the labels are laid out once and kept between frames (`_LabelCache`) instead of one `TextPainter` per item on every frame; and each item's PDF planogramas come from an index built when the rows load (`planogramasByItem`) instead of scanning every planograma's gôndolas for every item on every frame.
- Home's Hoje card and the automatic-marks card and page read their rows once per burst of changes (`Reloader`: a call during a run asks for one more run): a sync touching several collections no longer starts one full read per service at the same time. Histórico's open tab likewise reloads once per burst (queued on a microtask) instead of once per service that changed.

## [0.123.4] — 2026-12-13

### Fixed

- Planogramas: a gôndola's pages stay sharp when zoomed. They were drawn once as an image (`PdfPageView`) and magnified by an `InteractiveViewer`; now they are a document of their own (`PdfDocument.createNew`, its pages taken from the shared one) in pdfrx's `PdfViewer`, which redraws at every zoom, each page fitting the screen (`SequentialPagesLayout(fitMode: PdfFitMode.fit)`).

## [0.123.3] — 2026-12-13

### Changed

- Planogramas: PDFs open faster. `PlanogramaPdfs` keeps the last three PDFs read and the pdfrx documents opened from them (one document shared by a gôndola's pages and the whole PDF, which no longer parses the file again; screens `hold`/`release` it so it's never closed under them), names the source so pdfrx no longer hashes the whole file, and `warm`s a PDF as soon as a gôndola's sheet or the planograma's page opens.

## [0.123.2] — 2026-12-13

### Fixed

- Planogramas: a gôndola's pages, the whole PDF and the page count of a new PDF said "Não foi possível abrir o PDF" unless a PDF viewer had already run: pdfrx 3 only sets up its engine in `pdfrxFlutterInitialize()`, which its viewer widgets call but a bare `PdfDocument.openData` doesn't. Both calls now initialise it first.

## [0.123.1] — 2026-12-13

### Changed

- Mapa da loja: the gôndola sheet no longer has "Mais detalhes" (only the palete sheet keeps it).

## [0.123.0] — 2026-12-13

### Added

- Mapa da loja: tapping a gôndola (or any item in a PDF planograma) opens a short sheet (`MapaItemSheet`, `openMapaItem`): per planograma, "Abrir pág. N" (only its pages), "PDF inteiro", and Marcar feito / Pôr por fazer for its part (`markGondola`), then the notes; "Mais detalhes" opens `MapaItemScreen`. Other items open that page as before.
- Mapa da loja: paletes and meias paletes keep what they hold (`MapaItem.contents`, "Conteúdo"), shown when tapped, on their page and in the list view; examples in the demo.

### Fixed

- Planogramas: a gôndola takes as many PDF pages as needed; tapping its chip while assigning opens a − / + picker (it only switched between 1 and 2).

## [0.122.1] — 2026-12-12

### Fixed

- Planogramas: "Parcialmente feito" is offered only while a planograma is por fazer (on a done one it turned straight back into done); the whole PDF opens in pdfrx's viewer, and a gôndola's pages fit the screen, so scrolling and zooming no longer fight.

## [0.122.0] — 2026-12-12

### Added

- Mapa da loja: planogramas em PDF, complete: a tutorial step (Mapa da loja section version 9), the Novidades entry, an example over Corredor 4 in the demo (`simplePdfPages`, several pages) and the presentation page's Mapa line.

## [0.121.6] — 2026-12-12

### Added

- Mapa da loja: tapping a gôndola lists its PDF planogramas ("Planogramas em PDF" on its page); one opens only that gôndola's page or pages (`PlanogramaPagesScreen`, pdfrx), with "Ver PDF completo" for the whole file, also on the planograma's page.

## [0.121.5] — 2026-12-12

### Added

- Mapa da loja: picking a planograma's gôndolas on the map (`MapaScreen(assigning:)`): tap them in order (the first takes the start page), again to take one out; each chip switches between 1 and 2 pages or takes the gôndola out; a gôndola in another planograma asks "Passar para" or "Ficar nos dois". Opens after adding a planograma, from its "Editar gôndolas", and when a new PDF's pages don't match.

## [0.121.4] — 2026-12-12

### Added

- Mapa da loja → Planogramas (app bar): the list of PDF planogramas with filters, "Novo planograma" (level 3+: pick the PDF, name, "Começa na página") and each planograma's page: its gôndolas in order with their pages, Feito, Por fazer and Parcialmente feito (anyone), Substituir PDF and Apagar (level 3+).

## [0.121.3] — 2026-12-12

### Changed

- Mapa da loja: an item's colour and the plan's totals count the PDF planogramas it is in (`itemState(pdf:)`, `mapaSummary(pdf:)`): orange while any is por fazer for that gôndola.

## [0.121.2] — 2026-12-12

### Added

- Mapa da loja: `MapaPlanogramaService` saves the PDF planogramas, takes a gôndola out of another planograma ("Passar para") and replaces a PDF; the PDFs are kept like photos (`PhotoStore.addPdf`, `photo:<uuid>.pdf`, uploaded as `application/pdf`). Not shown in the app yet.

## [0.121.1] — 2026-12-12

### Added

- Mapa da loja: the `MapaPlanograma` model for planogramas kept as the store's PDF (`lib/models/mapa_planograma.dart`): the gôndolas in order with their pages from a start page, done as a whole or gôndola by gôndola, earlier PDFs kept in its history. Not shown in the app yet.

## [0.121.0] — 2026-12-12

### Removed
- Mapa da loja: the Ilha longa (0.119.0), never released; its "Novidades" entry goes too.

### Changed
- Mapa da loja: the Ilha pequena is 1 × 1 m (2 × 2 cells), not 2 × 2 m; its "Novidades"
  entry moves to 0.121.0 and says so. Tutorial section version 8.

## [0.120.0] — 2026-12-12

### Added
- Mapa da loja: an Ilha pequena (`MapaItemKind.ilhaPequena`), 2 × 2 m (4 × 4 cells), made
  in one size, drawn like the ilha and the same all round. The release note and the
  tutorial (section version 7) say so.

## [0.119.0] — 2026-12-12

### Added
- Mapa da loja: an Ilha longa (`MapaItemKind.ilhaLonga`), a long, narrow ilha of 4 × 1 m
  (8 × 2 cells), drawn like the ilha and the same all round, but resizable. The release
  note and the tutorial (section version 6) say so.

## [0.118.1] — 2026-12-12

### Changed
- Mapa da loja: a coluna is 1 × 1 m (2 × 2 cells), no longer 0,5 × 0,5 m. Colunas already
  drawn keep their cells; the demo's are the new size.

## [0.118.0] — 2026-12-12

### Added
- Mapa da loja: a new item kind, Expositor (`MapaItemKind.expositor`), 0,5 × 0,5 m, one
  cell, made in one size (`fixed`), the same all round (no front arrow), drawn as a square
  with a ring; it holds planogramas like the others.
- Mapa da loja: a Topo refrigerado (`MapaItemKind.topoRefrigerado`), a mural refrigerado the
  size of a topo, 1 × 0,5 m (2 × 1 cells), drawn and coloured like the mural. The release
  note and the tutorial (section version 5) say so.

### Changed
- Mapa da loja: the ilha is half a metre longer, 2,9 × 1,6 m (6 × 4 cells). Ilhas already
  drawn keep their cells (drawn at the new size where it fits them).

## [0.117.3] — 2026-12-12

### Changed
- A meia palete snapped to a gôndola sits half under it too, like a palete, but at one of
  two snap points, the middle of each half, so two fit a gôndola (one, centred, a meia
  gôndola; `gondolaSlots`: a meia palete every metre, a palete every 2 m along a longer run).
  Undoes 0.117.2's meia palete touching the front. The release note and the tutorial say so.

## [0.117.2] — 2026-12-12

### Fixed
- Only a palete snaps across a gôndola's front, half under it; a meia palete snaps touching
  the front from outside again, as in 0.117.0. The release note and the tutorial say so.

## [0.117.1] — 2026-12-12

### Changed
- A palete or meia palete snapped to a gôndola sits across its front, half under it (drawn
  under the gôndola), centred along it, instead of touching it from outside. So a palete, not
  only a meia palete, may now share a gôndola's cells (`sitsInGondola`). The 0.117.0 release
  note and the tutorial say so.

## [0.117.0] — 2026-12-12

### Added
- Mapa da loja: a palete or meia palete placed within 1,5 m in front of a gôndola or meia
  gôndola snaps against its front, centred along it (`snapToGondola`), drawn off the 50 cm
  grid through the new `MapaItem.nudgeX`/`nudgeY`, cleared when moved, turned or resized by
  hand (Desfazer restores it). Pointing at the gôndola itself still puts a meia palete in it.

### Changed
- A gôndola is 2 × 0,5 m (4 × 1 cells, one module drawn every 2 m), a meia gôndola 1 × 0,5 m
  (2 × 1) and the mural refrigerado, a gôndola's size, 2 × 0,5 m; those already drawn keep
  their cells. The tutorial's Mapa section is at version 4.

## [0.116.1] — 2026-12-12

### Changed
- The presentation page's features also list the Mapa da loja and Informações with the
  fornecedores.

## [0.116.0] — 2026-12-12

### Added
- Mapa da loja: with Apagar, a drag draws a box and deletes, after asking ("Apagar 2 itens e 1
  parede?"), every item and wall wholly inside it, drawn red while dragging
  (`itemsInside`, `wallsInside`, `MapaItem.hasRecords`); one Desfazer brings them all back.
- With Mover, a drag from empty space picks the items wholly inside the box as a group
  (outlined; the bar says how many and deletes them); dragging any of them moves them all
  (`groupDelta` stops the group at the grid's edge; refused onto another item), undone in one
  step. A tap picks one again. With these two tools a one-finger drag no longer pans the
  view: two fingers or the middle mouse button do. The tutorial's Mapa section is at
  version 3.

## [0.115.0] — 2026-12-12

### Added
- Mapa da loja: while placing, the ghost shows an arrow out of its front (`ghostArrow`,
  `_drawFrontArrow`) for the kinds that face one way (`MapaItemKind.hasFront`: not the ilha,
  coluna, palete or meia palete).

### Changed
- The mural refrigerado is a gôndola's size, 1 × 0,5 m in 2 × 1 cells (was 1 × 0,9 m in
  2 × 2); murals already drawn keep their cells. The demo's murals are one cell deep.

## [0.114.1] — 2026-12-12

### Fixed
- Mapa da loja keeps framing the store as its rows arrive after it opens (the first sync,
  another phone), until the view is moved or zoomed by hand (`_viewTouched`); never while
  editing. On the 300 × 300 m plan the store could be out of view.

## [0.114.0] — 2026-12-12

### Added
- Informações → Fornecedores (`FornecedoresScreen`): the store's suppliers with their codes,
  by name, searched by name, code or note; each one copies its code, shares by WhatsApp, edits
  and deletes, and the list shares whole. They are `InfoEntry` rows in the `fornecedores`
  bucket with the new `code` field (helpers in `lib/models/fornecedores.dart`; a code another
  fornecedor has is refused). Example rows in the demo; the tutorial's Informações section is
  at version 2.

## [0.113.0] — 2026-12-12

### Added
- Mapa da loja: the middle mouse button drags the plan with any tool (`_middleDown`): it
  never places, opens or deletes, even as a click.

### Changed
- Mapa da loja's grid is 600 × 600 cells, 300 × 300 m (was 160 × 120, 80 × 60 m; plans
  drawn before keep their place in the top left corner). Zoomed out, the grid lines thin out
  to every 5, 10, 50 or 100 m so they never come closer than 6 pixels (`gridStep`).

## [0.112.2] — 2026-12-12

### Added
- The Automáticas' acertos de stock show their total, benefício less quebra
  (`Auto2Entry.acertosTotalCents`, also written to the row's JSON; `formatSignedCents`, "+1,50"
  / "−2,50"): in the sheet as it is typed, the WhatsApp message, Histórico, the search text
  and Estatísticas (`auto2AcertosTotalCents`). The 0.112.0 release note says so.

## [0.112.1] — 2026-12-12

### Changed
- The Automáticas' acertos de stock are values in euros, not a quantity: on Sim, Quebra (€)
  and Benefício (€), both optional but at least one above 0 (`Auto2Entry.houveAcertos`,
  `acertosQuebraCents`, `acertosBeneficioCents`; a 0.112.0 row's `acertos` is read as the
  answer only). Estatísticas sum them (`auto2QuebraCents`, `auto2BeneficioCents`). The
  0.112.0 release note now says so.

## [0.112.0] — 2026-12-12

### Added
- Listas 2.0 → Automáticas asks, for each item sent, "Houve acertos de stock?" (Não / Sim);
  Sim asks how many. Kept in `Auto2Entry.acertos` (0 for Não, null on older rows), kept as
  a draft until sent, and shown in the WhatsApp message, Histórico, the search text and
  Estatísticas (`auto2Acertos`). The tutorial's Listas 2.0 section is at version 7.

## [0.111.2] — 2026-12-12

### Changed

- Mapa da loja: with Ver, the item under the mouse that a click opens (one with `details`)
  shows a stronger green than a done one, with a thicker outline (`_hovered`,
  `_PlanColors.hover`), and the pointer becomes a hand.

## [0.111.1] — 2026-12-12

### Changed

- Mapa da loja: the mural refrigerado is as long as a gôndola module, 1 × 0,9 m (2 × 2
  cells); a run of them is one item stretched with ◢, or one per module.

## [0.111.0] — 2026-12-12

### Changed

- Mapa da loja: every kind has its real size (`MapaItemKind.real`, now required) and is
  placed in the fewest cells that hold it: gôndola 1 × 0,5 m (one module), meia gôndola
  0,5 × 0,5 m, topo 1 × 0,5 m, arca 2 × 0,9 m, mural refrigerado 2,5 × 0,9 m, caixa
  2,4 × 1 m, porta 1 × 1 m, coluna 0,5 × 0,5 m; the ilha and the paletes as before. Only
  the kinds made in one size are never resized (`fixed`: paletes, the ilha, the meia
  gôndola); an item resized away from its kind's cells fills them (`drawnAtRealSize`), so
  older items and runs keep their size. "Ajustar à grelha" shows for the kinds whose real
  size leaves part of a cell empty (`offGrid`). The demo's caixas are the new size.

## [0.110.1] — 2026-12-12

### Changed

- Mapa da loja: "Ajustar à grelha" moves from the selection bar to a floating button beside
  ↻ (also the S key), shown for a kind made in one size while placing it or with it picked
  in Mover. While placing it applies to the next items (`_placingFitsGrid`, kept from one
  to the next; the palette's size follows, `kindSizeText`'s `fitsGrid`).

## [0.110.0] — 2026-12-12

### Added

- Mapa da loja: "Ajustar à grelha" in Mover's selection bar, for the kinds made in one size:
  the item fills its cells instead of being drawn at its real size (`MapaItem.fitsGrid`,
  `realSize`; Desfazer undoes it; "Tamanho real" turns it back).

### Changed

- Mapa da loja: the ilha is four paletes, 2,4 × 1,6 m (`real`, 5 × 4 cells, no longer
  resized). Gôndolas show over the meias paletes standing in them and are picked first
  there (`drawOrder`).

## [0.109.1] — 2026-12-12

### Changed

- Mapa da loja: a meia palete may stand in a gôndola or a meia gôndola's cells, as a
  planograma sometimes asks (`sitsInGondola`, `canShareCells`; `overlapsItem` takes the
  kind). It is drawn over the gôndola and picked first (`drawOrder`, `itemAt`), whichever
  was placed first; anything else still never overlaps.

## [0.109.0] — 2026-12-12

### Added

- Mapa da loja: Meia palete (`MapaItemKind.meiaPalete`, 0,8 × 0,6 m).

### Changed

- Mapa da loja: kinds made in one size (`MapaItemKind.real`: the palete, 1,2 × 0,8 m, and
  the meia palete) cover the fewest cells that hold them (3 × 2 and 2 × 2), are drawn at
  their real size centred in them and can't be resized (`resizable`); their size reads as
  the real one (`kindSizeText`, `itemSizeText`). Paletes saved at 2 × 2 draw within it.

## [0.108.0] — 2026-12-12

### Added

- Mapa da loja: Meia gôndola (`MapaItemKind.meiaGondola`, 1 × 0,5 m), one-sided and drawn
  like the gôndola, with planogramas, expositores and paletes.

## [0.107.2] — 2026-12-12

### Changed

- Mapa da loja: Rodar works while placing and while moving, mid-drag included
  (`_rotateNow`): a ↻ button floats over the plan whenever there is something to turn (tap
  it with another finger while one drags), the R key, and the mouse's right button (the
  browser's menu is off while the map is open). A moved item keeps the turns given on the
  way (`_moveTurns`). The palette's and the selection bar's own Rodar buttons are gone.

## [0.107.1] — 2026-12-12

### Changed

- Mapa da loja: a gôndola is one-sided, 4 × 1 cells (2 m × 50 cm) when placed, its back
  drawn thick and its front open, so `turns` says which way it faces; two back to back
  make a double-sided aisle (the demo's corredores are pairs). Labels on narrow items stay
  readable.
- Colocar: with a mouse, the ghost of the chosen item follows the pointer (`onPointerHover`,
  hidden when it leaves the plan), turns with Rodar and drops with a click; with a finger it
  shows as soon as the finger touches.

## [0.107.0] — 2026-12-12

### Changed

- Mapa da loja is now a floor plan drawn like an architect's: a 160 × 120 grid of 50 cm
  cells (`mapaCols`, `mapaRows`, `mapaCellMeters`), walls on the grid lines (`MapaParede`,
  one synced row per wall) and items on the cells (`MapaItem`: `MapaItemKind` gôndola,
  topo, ilha, arca, mural refrigerado, caixa, porta, coluna, palete, each with its own
  symbol, size and `turns`; the kinds with `details` keep the planogramas, expositores,
  paletes and notes the zones had, in `MapaItemScreen`). Editar planta has tools like a
  building game: Parede (drag along the lines, `snapWall`), Colocar (a palette; tap or drag
  a ghost, red where it won't fit), Mover (drag, resize by the ◢ corner, Rodar,
  `turnedRect`, rename), Apagar (`wallNear`) and Desfazer for the visit's changes. One
  finger works the tool, two pan and zoom (raw pointers, no long press); the mouse wheel
  zooms and ⛶ fits the plan. Light theme on paper, dark theme as a blueprint. Items never
  overlap.
- The first map's zones (`MapaZona`) are deleted everywhere when the map opens
  (`MapaService.dropOldZones`, through the `OldMapaZona` stand-in); the demo has a whole
  store plan.

## [0.106.0] — 2026-12-11

### Added

- Tarefas por confirmar has "Dispensar todas" for the admin: after asking, every automatic
  mark waiting for a confirmation gets `AutoMark.dismissedAt` and leaves the list (and Home's
  card). The tasks stay done by whoever the app picked and still count as by the app in
  Estatísticas; Tarefas and Histórico say "Automática · dispensada". Each is saved as a
  correction (`editedAt`), so it wins over an older copy from another device.

## [0.105.1] — 2026-12-11

### Fixed

- Sync pulls before it pushes. A device opening the day before its first sync (the desktop
  website, say) made an empty row for it that was newer than the server's. Pushed first, it
  replaced the day the other phones had marked and confirmed (last write wins), and the
  automatic marks came back unconfirmed until those phones synced again. Pulled first, the
  empty row merges with the server's copy before it goes up.

## [0.105.0] — 2026-12-06

### Added

- Estatísticas has a Dia view next to Semana and Mês (`StatsPeriodKind.day`: one service day,
  05:00 to 05:00, labelled "Sábado, 6 de dezembro"), with the arrows moving a day at a time.

## [0.104.0] — 2026-12-06

### Added

- Loja → Mapa da loja (`MapaScreen`, `MapaZonaScreen`, `MapaService`, synced `MapaZona` rows):
  the store's floor plan drawn on a grid by level 3+ (`StoreAccess.canEditMapa`: hold and drag
  to draw, move or resize a zone; tap to rename or remove), each zone with its planogramas
  (done by whom and when, or por fazer), expositores, paletes, meias paletes and notes,
  coloured by state, with totals under the map and a list view. Demo zones, and a tutorial
  section (`mapa`, version 1).

## [0.103.0] — 2026-12-06

### Added

- Loja → Dia da loja (`DiaLojaScreen`, `DiaLojaService`, synced `DiaLoja` rows): the store's
  daily sales and quebra report kept as images for everyone to read, newest first, zoomable;
  level 3+ adds them (camera or gallery, several images at once, for a chosen day) and removes
  them (`StoreAccess.canManageDiaLoja`). Tutorial: a step in Documentos (version 3).

## [0.102.1] — 2026-12-06

### Changed

- Histórico has fewer tabs (`HistoricoTab`): Tudo, Tarefas, Automáticas, Visível, Camiões,
  Inventários, Pedidos, and one Listas 1.0 tab (chips for Abertura, Automáticas, Relatório,
  Visual), shown only when the store has 1.0 lists. Tudo is a card per day (Hoje, Ontem, the
  date; how many records) with a line per record by time, a coloured circle per kind, filter
  chips by kind, Pedidos included; tapping a line opens its tab. Tarefas shows the newest day
  open, with a progress bar per day.

## [0.102.0] — 2026-12-06

### Added

- Reunião · 14h and Reunião · 22h are Diárias (`reuniao_tarde`, `reuniao_noite`; fields
  `reuniaoTarde*` / `reuniaoNoite*` on `DailyTasks`), with windows 14:00–15:00 and 22:00–23:00
  that a Chefe can change, marked by the app like the others from today
  (`taskAutoMarkSince`). Home's "Hoje" card counts each only from its window's start. They show
  in Histórico, a person's page, Estatísticas and the demo.

## [0.101.2] — 2026-12-06

### Fixed

- A task done by several people no longer breaks its card: `PersonInitialsRow` overlaps at most
  three initials, then "+N", in a fixed width, with every name in its tooltip (it was a `Wrap`
  with unbounded width, so four or more people squeezed the task's name off the card or
  overflowed it).

## [0.101.1] — 2026-12-04

### Changed

- The computer's Home dashboard shows Listas 2.0 (Automáticas and Visível as tabs, `_Listas2Tabs`)
  beside the Diárias instead of the Listas 1.0 Lista de Abertura. The side menu's title shrinks
  instead of overflowing.

## [0.101.0] — 2026-12-04

### Added

- Horas das tarefas → "Marcar como feitas por Alguém" (`TaskWindowService.autoMarkSomeone`, off by
  default): `AutoMarkService` credits every task it marks to `someoneName`, regardless of the
  horário, instead of picking someone on shift. Store-wide and synced: kept in the `auto` of a
  reserved `TaskWindow` row (`autoMarkSomeoneKey`), so every phone that marks agrees. The
  tutorial's Tarefas section says so (version 7).

## [0.100.1] — 2026-12-04

### Changed

- The person page has a Remover button in its app bar (`canDeletePerson`), besides the long press
  in Pessoas; both ask through `confirmRemovePerson`. The tutorial's Pessoas step says so
  (section `pessoas` version 2).

## [0.100.0] — 2026-12-04

### Added

- "Alguém" in the person picker (`someoneName` in `lib/models/names.dart`, `someonePerson`): for a
  task, list or record done by someone unknown, without a Person to add. Picked, it's the only
  one, and its name is saved like any other. Not offered to say who confirms an automatic mark or
  who marks a task Não feita (`allowSomeone: false`).

## [0.99.0] — 2026-12-04

### Added

- Loja (`LojaScreen`, `lojaDestination`): a Home button opening the store's management pages,
  `lojaDestinations` (Pessoas, Horários, Informações, Documentos, Estatísticas for level 3+), plus
  Avisos (linked to a person), Membros (with a store) and Horas das tarefas
  (`canEditTaskWindows`), which also stay where they were.

### Changed

- Home keeps the day's work: Camiões, Listas 2.0, Inventários, Tarefas, Pedidos, Histórico, Loja,
  Erros e sugestões. The computer's side menu lists Loja in place of its pages and stays on it
  while one is open. The tutorial's Home step follows (section `inicio` version 7).

## [0.98.0] — 2026-11-21

### Added

- Diárias: the Lista Visível and the Lista Automática are tasks like the others (`lista_visivel`,
  `lista_automatica` in `fixedDailyTaskKeys`, with `DailyTasks.listaVisivel*` /
  `listaAutomatica*`). A Listas 2.0 Visível or Automáticas send ticks that day's list
  (`DailyTasksService.tickList`, `tickListTask`: marked by the sender, made theirs when the app had
  marked it, its pending number filled). They're also marked by hand with ✓ / ✗ and no number, and
  by the app once their hours end (Visível 05–14, Automática the whole day; Definições → Horas das
  tarefas). A Lista Visível marked without a Visível has "Número por preencher": filling it saves
  a Visível with those itens picados (`Visivel2Service.add(fillsPending:)`). The app never marks
  them for days before 22 November 2026 (`taskAutoMarkSince`). A send saved by a phone on an
  older version ticks the list when the app's run finds it. Estatísticas count them; a send
  credits its people only once.

## [0.97.15] — 2026-11-21

### Fixed

- Website: one tab at a time uses the data, in every browser, not only Chrome on Android. Each
  tab keeps the rows in memory and never hears of another tab's writes, so a second tab saved
  stale copies over the first's changes even where drift shares the database. The newest tab now
  takes over (the `livre_servico_db` Web Lock, taken with `steal`, `holdDatabaseTab`): the older
  one reloads to "A aplicação foi aberta noutro separador" with "Usar aqui" (`takeSentAway`),
  instead of the new tab being refused, which also blocked a confirmation link opened in a new
  tab. A refused lock request no longer leaves the page loading forever.
- Website on an iPhone: the safe area is also read when it arrives after the viewport change
  without a resize (a `ResizeObserver` on the probe, and a few reads in the first seconds).

## [0.97.14] — 2026-11-21

### Fixed

- Website on an iPhone: the notch and home bar are now kept clear, as in the phone app. Flutter's
  web engine reports no safe area, so every `SafeArea` did nothing and bottom buttons sat under
  the home bar in the home-screen app; the page now covers the screen (`viewport-fit=cover`) and
  `MaterialApp.builder` adds the browser's `env(safe-area-inset-*)` to the `MediaQuery`
  (`browserSafeArea`, `withBrowserSafeArea`).
- Website on Chrome for Android: two tabs could overwrite each other's changes. Without
  SharedWorker, drift keeps one copy of the database per tab (`unsafeIndexedDb`); now only one tab
  at a time opens it (a Web Lock, `claimSingleTab`) and another says "A aplicação já está aberta
  noutro separador", with "Tentar de novo".
- Website: Home asks the browser to keep the site's data (`navigator.storage.persist`), which
  Safari otherwise erases after a week without a visit.
- Website: the backup export, where the browser shares files, is built first and shared from
  "Partilhar" in a dialog, since Safari refuses a share that comes long after the tap.
- Definições → Aparência: "Automático" no longer breaks in two on a narrow phone (the icons only
  show from 420 px).

## [0.97.13] — 2026-11-21

### Fixed

- Marking a Diária or Semanal (feita or não feita) could be lost: when a sync reloaded the day
  while "Quem concluiu?" was open (any change pulled, or a number typed three seconds before),
  the tab marked its old copy but saved the reloaded one, so the tick never showed and nothing
  was kept (reported for the Validades · Noite). The tab now reads the day or week again once
  the picker closes and marks that copy. A typed number is set on the row the tab holds now and
  read from its field when marking, not from when the row was built.

## [0.97.12] — 2026-11-21

### Changed

- Erros e sugestões (admin inbox): the one "Exportar tudo" button became two, one exporting
  the errors and one the suggestions, each as its own text file (`feedbackExportText(kind:)`).

## [0.97.11] — 2026-11-21

### Changed

- A task the app marks by itself is now credited to one person instead of everyone on shift:
  of the Livre Serviço people working during its window, whoever was credited with that task
  the fewest times in the last 30 days (by hand or by the app), then the one credited longest
  ago (`pickAutoMarkPerson`, `AutoMarkService.rotationDays`). A catch-up over several days
  keeps rotating. Marks already made keep their names.

## [0.97.10] — 2026-11-21

### Fixed

- Exports on the website (Erros e sugestões, backup, Diagnóstico) failed with "TypeError:
  x0.canShare is not a function" in browsers without Web Share (desktop Firefox, Chrome on
  Linux): share_plus only falls back to a download for dart2js's error, not the WebAssembly
  build's. `share_file.dart` now downloads the file itself when the browser can't share files,
  or when sharing fails in a browser.

## [0.97.9] — 2026-11-20

### Changed

- Faster start: `LocalDb` reads every row as text at startup and decodes each collection the
  first time it is read (`_ensure`), the rest after the first frame (`LocalDb.preload`). On two
  years of rows (about 22 700), the wait before the app shows went from about 190 ms to 45 ms;
  the long Automáticas history is decoded in the background. A collection decodes in an isolate
  from 1 MB of text (was from 1000 rows: starting an isolate cost more than decoding a few
  hundred KB), on the web in pieces so the page keeps drawing. `count` and `pendingCount`
  work on the text before decoding; `exportJson` is now async, so a backup always holds every
  row.

## [0.97.8] — 2026-11-20

### Changed

- Faster reads over a long history (measured on two years of rows, about 22 700): each row
  read no longer builds throwaway local dates (`noDate` and the sync fields' epoch are shared;
  every local `DateTime` costs a time zone lookup), so building rows takes about half the time.
- One day's Automáticas, camiões and 1.0 Automáticas are found by comparing with the day's
  05:00–05:00 range (`inServiceDay`) instead of working out each row's service day: about
  100 ms → 2 ms. `StatsPeriod.holds` compares the same way.
- Histórico (Tudo, the Diárias' Listas 2.0 counts) and a person's activity group by service
  day through `groupByServiceDay`, once per day instead of once per row.
- Estatísticas read the rows `LocalDb` already keeps decoded (`allReadOnly`), so reloading them
  after a change takes about 5 ms instead of 280 ms; computing a month, 145 → 26 ms.

## [0.97.7] — 2026-11-20

### Fixed

- On the days the clocks change, shifts from a person's own hours (no horário day) started and
  ended an hour off: `shiftSpanOn` builds them from the date's fields, like `HorarioDia.spanOn`.
- The day before the clocks go forward, Home's birthday line said "hoje" for tomorrow's
  birthday (midnight to midnight is 23 hours then): the days apart are counted in UTC.
- A pedido became overdue an hour early or late on those days.

## [0.97.6] — 2026-11-20

### Fixed

- Importing a backup no longer strips every person's role (`role` holds a `Role` name since
  0.68.0; only an old pre-0.32.0 cargo string is dropped), which made every Chefe, Gestor and
  Gerente an Operador.
- The service day between 00:00 and 01:00 on the Monday after the clocks go forward was the
  Saturday (24 hours back is two dates then): `currentServiceDay` takes the day before from the
  date. Histórico's Tudo and the person page group by it too instead of their own copies.
- A sync still running for the previous store no longer counts as this connection's first
  sync after switching store, so the automatic marks wait for the new store's data.

## [0.97.5] — 2026-11-20

### Fixed
- When two phones changed the same day before syncing, a task neither had marked took its fields
  whole from the copy saved last: artigos carried to the next Validades, or a number typed before
  ticking, were lost when the other phone saved later without touching that task. Now the copy
  that holds something wins over one that holds nothing (`_touched` in `task_merge.dart`), and a
  Validades window's carried artigos travel with its count (`validades*Carried` in
  `dailyTaskFields`).
- The camiões and the 1.0 Automáticas of a service day are found by service day instead of by
  adding 24 hours, so on the weekends the clocks change no entry shows under two days or none
  (an Automáticas list saved at exactly 05:00 was also left out).
- A weekly custom task's week ends at Monday 05:00 also in the weeks the clocks change, so the
  automatic mark no longer comes an hour early or late.
- Marking a Diária or Semanal as done on another day or week where it was already done no
  longer replaces who did it ("já foi feita"), like Não feita already did.

## [0.97.4] — 2026-11-20

### Changed
- Major package upgrades: drift 2.31.0 → 2.35.4, drift_flutter 0.2.8 → 0.3.1, sqlite3 2.9.4 →
  3.9.1, pdfrx 2.13.1 → 3.0.0 (3.0.1 and up need a newer Flutter), xml 6.6.1 → 7.1.0.
  - sqlite3 3 loads SQLite through a build hook (a prebuilt library downloaded from its GitHub
    release when building) instead of `sqlite3_flutter_libs`; `test/flutter_test_config.dart`,
    which pointed Linux tests at `libsqlite3.so.0`, is gone.
  - `web/sqlite3.wasm` (sqlite3-3.9.1) and `web/drift_worker.js` (drift-2.35.4) replaced from
    those releases; checked in a browser: the demo and the saved IndexedDB database open.
  - drift 2.35.1 fixes writes made inside a transaction not reaching IndexedDB on the web.
  - `XmlName('id')` → `XmlName.qualified('id')` in `parseHorarioXlsx`.

## [0.97.3] — 2026-11-20

### Fixed
- Typing an hour after 12 in a time picker's keyboard mode (Horas das tarefas, a camião's
  arrival, a person's shift) said "Introduza uma hora válida" in a browser or on a phone set to a
  12-hour clock: the picker showed 24 hours but checked the device setting. The app now always
  uses 24 hours (`alwaysUse24HourFormat` in `MaterialApp.builder`).

### Added
- Widget tests for Pedidos (create, finalize, late, cancel), Horas das tarefas (change and put
  back a task's hours, a window ending before it starts, custom tasks) and Pessoas (search, open,
  remove, an operador's limits).

## [0.97.2] — 2026-11-20

### Changed
- The two largest files split into `part` files, nothing else changed: the Diárias' row widgets
  and the Validades dialog left `daily_tasks_tab.dart` for `lib/screens/tabs/daily_tasks/`, and
  `account_service.dart`'s types, error texts, and the feedback and admin RPCs (as the
  `FeedbackCalls` and `AdminCalls` extensions) went to `lib/services/account/`.

## [0.97.1] — 2026-11-20

### Changed
- Packages upgraded within their current constraints (`flutter pub upgrade`: 34 in the lock
  file, among them pdfrx 2.11.0 → 2.13.1, file_picker 13.1.0 → 13.4.0, archive 4.3.0 → 4.7.1,
  shared_preferences_android 2.4.28 → 2.5.5). drift and sqlite3 are unchanged, so the web's
  `sqlite3.wasm` and `drift_worker.js` stay as they are.

## [0.97.0] — 2026-11-20

### Added
- **Estatísticas** (`StatsScreen`, a Home button for level 3 and up, `StoreAccess.canSeeStats`):
  a service week (Monday to Sunday) or a month, with arrows to earlier ones. Each task (the fixed
  Diárias and Semanais, then the custom daily and weekly ones) counts the times it was due once
  its hours were over: done by hand, by the app (`AutoMark`), não feita or with no mark; a task
  only counts from the first day anyone ever marked it, so days from before the app don't count
  against it. Then the Diárias per day, the não feitas with their reasons, Validades (artigos and
  how many were left, per turno), Listas 2.0 (Automáticas per item, Visível), camiões (paletes,
  mistas, expositores), inventários done and late, pedidos created and finished, and what each
  person did by the names on the rows. Shared by WhatsApp (`statsText`). The logic is pure
  (`computeStats`, `StatsPeriod` in `lib/models/stats.dart`); `loadStatsInput`
  (`lib/services/stats_service.dart`) reads the rows. Home's buttons now rebuild when the
  account changes. Tutorial section `estatisticas` (version 1).

## [0.96.0] — 2026-11-20

### Added
- **Definições → Diagnóstico** (`DiagnosticScreen`, also "Ver diagnóstico" in the app bar's
  sync sheet): the connection, the last sync and its error, the changes waiting by collection,
  the pull cursor, the phone's clock against the server's (`clockOffsetText`), the last 20
  syncs of the session (`SyncService.log`: rows sent and received, time taken, or why it
  failed), whether this phone marks tasks by itself and if not why (`autoMarkBlockedReason`),
  its last run (`AutoMarkService.lastRunAt` / `lastRunMarked` / `lastRunError`), the marks
  waiting confirmation and the rows kept per collection (`LocalCollection.count`).
  "Sincronizar agora", "Verificar tarefas agora", and "Partilhar" as a text file
  (`diagnosticText`, `lib/models/diagnostic.dart`).

## [0.95.1] — 2026-11-19

### Changed
- **Tasks merge task by task, by one clock.** Each mark and correction keeps its time
  (`TaskStamp` on `DailyTasks` / `WeeklyTasks`, `CustomTaskEntry.editedAt`), in the server's
  time (`ServerClock`, the phone's clock plus the offset measured each sync with the new
  `server_now` RPC, migration `20261119120000_server_now.sql`, kept for offline use;
  `SyncMeta.stamp` uses it too). When sync meets two copies of a day, week or custom entry, it
  merges them task by task (`mergeTaskRows`, `mergeEntries`: marked beats unmarked, the latest
  correction wins, by hand beats the app, then the earliest mark) instead of keeping one phone's
  whole copy, and sends the result back in the same sync. A tick made offline is no longer
  lost to an automatic mark from another phone.
- Only phones that see Livre Serviço's whole schedule mark tasks by themselves
  (`StoreAccess.canAutoMark`: the admin or signed out, level 4 and up, a level 3 of Livre
  Serviço), so the right people are credited.
- The first run marks no window that closed before it (`autoMarkSince` is now a moment).

## [0.95.0] — 2026-11-19

### Added
- **Tarefas marcadas sozinhas.** Each task has a window in the service day (`TaskWindow`, a new
  synced collection keyed by task key, with `defaultTaskWindow`: Kiwi Abertura 05–09, Alterações
  de Preço 05–07:30, Temperaturas 05–12, Quadro 05–14, Validades Manhã 05–14 / Noite 19–05, Kiwi
  Fecho 19–22; the Semanais their whole weekday; custom daily tasks the whole day, weekly ones the
  whole week, one-off never). `AutoMarkService` (at start, on resume, every minute and after each
  sync; while a store is connected only once this session synced) marks every task whose window
  closed and nobody marked (feita or não feita), by the Livre Serviço people whose shift overlaps
  it (`autoMarkPeople`, from the horário); nobody working leaves it pending. Up to 7 days back,
  never before the device's first run (`autoMarkSince`). An automatic mark keeps an `AutoMark`
  (`autoMarks` on `DailyTasks` / `WeeklyTasks`, `autoMark` on `CustomTaskEntry`).
- Tarefas and Histórico show "Automática · por confirmar"; level 2 and up (`canConfirmTasks`)
  "Rever" it: Confirmar (who confirmed), Alterar quem fez (becomes a manual mark) or Não foi
  feita. Home's `AutoMarksCard` opens `AutoMarksScreen`, every unconfirmed mark of the week.
- A number can be left empty: `pendingCounts` on the Diárias / Semanais rows (and a null custom
  count) shows "Número por preencher" with "Preencher"; an automatic Validades mark also asks
  later how many artigos were left, carried as before.
- Definições → Horas das tarefas (`TaskWindowsScreen`, level 3 and up, `canEditTaskWindows`):
  each task's hours and an on/off switch for marking it by itself. The Validades windows follow
  them (`validadesStateAt(window:)`). Demo rows and a tutorial page (`tarefas` version 5).

## [0.94.0] — 2026-11-19

### Added
- **Validades: what was left passes on.** Marking a Validades window feita or não feita first
  asks how many artigos were left (`askValidadesLeft`; empty is 0). They are kept on the row
  (`validadesManhaLeft` / `validadesNoiteLeft`) and added to the next window's count
  (`DailyTasksService.carryValidades`, `nextValidadesWindow`: Manhã → the same day's Noite,
  Noite → the next service day's Manhã), noted there as `validades*Carried` ("Inclui 4 da
  Manhã"). A next window already marked takes nothing (a snackbar says so). The left amount
  shows under the task, in the WhatsApp message and in Histórico. Demo rows show both.
  Tutorial section `tarefas` raised to version 4.

## [0.93.0] — 2026-11-19

### Added
- **Rodar documentos.** The document viewer's app bar has a "Rodar" button that turns every
  page a quarter clockwise (`PdfPage.rotatedBy` on the open `PdfDocument`, loaded without
  progressive loading so the turn sticks). The turn is kept on the device per file name
  (`SettingsService.documentTurns`, not synced), so a new version of a file starts upright.
  Tutorial section `documentos` raised to version 2.

## [0.92.0] — 2026-11-19

### Changed
- **The profile before the Excel.** A day is now: an ausência, then a change made in the app,
  then the person's profile, then the imported file (`HorarioIndex.baseDayOf`). Profile folgas
  (when set) decide the folgas: a folga weekday is Folga, a file Folga on another weekday is a
  working day (unless the profile has no hours, so there is no shift to show). Profile hours
  (both set) replace the hours of every working day. The file's other days off (F, A, LP,
  unknown codes) stay. `HorarioDia.fromProfile` marks those days; the day sheet shows a
  "Perfil" line. A change equal to that day is not kept; `linesOn(people:)` gives the same days.

### Added
- **"Só horas"** on the day sheet: a change with entrada and saída and no code (code '' with
  hours is a shift; with none, nothing). A re-import always lists such a change. A swap carries
  a day of hours only.

## [0.91.0] — 2026-11-18

### Added
- **Horário changes in the app.** Level 3 and up (and the admin, `canEditHorarios`) tap a
  linked person's day in Horários (Dia, Semana, Mês) and set another code: the month's shift
  codes (most used first, with their hours), `FO`, `F`, `A` (sick, for now) or `LP`, or "Outro
  código" (a shift code the month doesn't know asks for its entrada and saída). "Trocar com…"
  swaps two people's days; "Repor o do ficheiro" undoes. Each change is a synced
  `HorarioAlteracao` row (one per person and day, keyed online `'<person>/<yyyy-mm-dd>'`) with
  who, when and what the file said; it wins over the imported file everywhere the horário is
  read. Changed days get an orange dot (an "alterado" tag in Dia), and tapping one shows who
  changed it, for everyone.
- Re-importing a month lists the changes the new file contradicts, each with a "Manter"
  switch (on by default); changes the file now agrees with are dropped on their own.
- Demo: a person off sick today and another called in on a folga. Tutorial: Horários → "Mudar
  um dia".

## [0.90.0] — 2026-11-18

### Added
- **Horários from Excel.** Level 3 and up (and the admin) import a month straight from the
  store's `.xlsx` file (Horários → Importar horário): the "Plano" sheet gives each person's code
  per day, the "Horário" sheet each code's entrada and saída (pausas ignored). Off codes: `FO` /
  `.FO` Folga, `F` Férias, `A` Ausência, `LP` Licença parental; any other code without hours is
  off, shown as the code (`DC`, `DO`, `LIBR`), and an unknown one is warned about on import.
  Excel names are matched to people (remembering earlier imports, never guessing between two);
  unmatched lines get a picker. One synced `HorarioMes` row per month (keyed online by the
  month); re-importing replaces it. Parsed with `archive` + `xml` (now direct dependencies), in
  the background, on the phone and the web.
- Horários screen (Home button and side menu) with Dia (Hoje / Amanhã, by Dia / Noite, then
  Fora), Semana (Monday–Sunday grid) and Mês (the whole month, names fixed, days scrolling),
  coloured by Abertura / Intermédio / Fecho / Noite / ausente.
- "Os meus próximos dias" card on Home for an account linked to a person on the horário, and
  "Próximos dias" on each person's page.
- Demo: this month's and next month's horário for Livre Serviço.
- Tutorial: a Horários section; Início updated.

### Changed
- "A trabalhar agora", the Hoje card's counts, the task picker, Pessoas' "Hoje · 06:00–15:00"
  and the folga / férias tags read the horário on the days it covers: an ausência in the app
  wins, then the horário, then the fixed folgas and entrada/saída (`horario:` on `offLabelOn`,
  `awayTagOn`, `offNoteOn`, `shiftSpanOn`, `onShiftAt`, `shiftCountsOn`,
  `buildPeopleSections`; new `shiftTextOn`).
- Política de Privacidade (2026-11-18): every member of the store sees its horário.

## [0.89.2] — 2026-11-10

### Fixed
- Inventários: on a narrow phone, a card's status and date overflowed the card (a striped bar)
  when the day had two digits, e.g. "Por fazer desde 10/11". They now wrap to a second line.

## [0.89.1] — 2026-11-10

### Improved
- Sync status: photos taken here and not yet uploaded count too ("2 alterações e 1 foto por
  enviar"), in the app bar's badge, its sheet and Conta (`SyncService.pendingPhotos`, counted
  after each sync and each save).

## [0.89.0] — 2026-11-09

### Added
- Sync status on Home: while a store is connected, a cloud in the app bar shows whether
  everything was sent, a sync is running, the last one failed (amber, offline) or changes wait
  to be sent, with their count as a badge (`SyncStatusButton`,
  `lib/screens/widgets/sync_status.dart`). Tapping it opens a sheet with when it last synced,
  how many changes wait, and "Sincronizar agora". Conta shows the same count under its sync
  line. The count is the rows not yet pushed, deletes included (`LocalDb.pendingCount`,
  `SyncService.pendingCount`; 0 for an account that doesn't push).

## [0.88.7] — 2026-11-09

### Improved
- Website: a loading screen (icon, name, spinner, "A carregar…") instead of a blank page while
  the app downloads and starts, also when entering or leaving the demo, which reloads the
  page. It is plain HTML in `web/index.html`, in the theme chosen in Aparência, and `main()`
  hides it after the app's first frame (`hideWebLoader`, a conditional import).

## [0.88.6] — 2026-11-09

### Fixed
- Website: the app didn't open (blank page). The WebAssembly build loads `main.dart.mjs` as a
  JavaScript module, and LiteSpeed served it as `application/octet-stream`, which browsers
  refuse for modules. `web/.htaccess` now serves `.mjs` as `text/javascript`.

## [0.88.5] — 2026-11-08

### Fixed
- Erros e sugestões: changing a state or removing one in the admin's inbox did nothing in
  debug builds: `setState(() => _items = Future.value(...))` returns the Future, which
  `setState` refuses, so the change stopped before it was saved. Every such reload (the inbox,
  Mudanças de loja, Conta's transfer, the join code, a document) now uses a block body.

## [0.88.4] — 2026-11-08

### Fixed
- Erros e sugestões: a send, a new state, a removal or opening the inbox now reaches the other
  screens showing them at once (`AccountService.feedbackChanges`): the Todos tab, Home's
  Administração card and the Administração page, which until then waited for their timers.

## [0.88.3] — 2026-11-08

### Fixed
- Erros e sugestões (the admin's inbox): a new state, or a removal, shows at once instead of
  after the server answers and the list is read again; on an error it goes back to what it was.
  The 30-second refresh waits while a change is being saved.

## [0.88.2] — 2026-11-08

### Changed
- Tabs no longer repeat their own name as a heading: Listas 2.0's Automáticas and Visível, and
  Listas 1.0's Automáticas ("Nova lista automática") and Visual ("Nova lista visual").

## [0.88.1] — 2026-11-08

### Changed
- Listas 2.0 → Automáticas: the sections are a list (each with its count and, below, what is
  por tratar or sem stock, as typed); tapping one opens a bottom sheet with its three fields
  and "Enviar", instead of the chips under one set of fields. Tutorial updated.

## [0.88.0] — 2026-11-08

### Added
- Erros e sugestões: each message has a state (Novo, Visto, Em curso, Resolvido, Não será
  feito; `FeedbackStatus`) instead of only dealt with or not. The admin sets it from the
  inbox's menu (`set_feedback_status`); opening the inbox makes the new ones Visto
  (`mark_feedback_seen`). The export shows it.
- Erros e sugestões has two tabs, Escrever and Todos: everyone signed in reads every public
  message and their own, with its state and date and without the sender
  (`feedback_public_list`), refreshed every 30 seconds. Messages are public when sent from this
  version on (`send_feedback`'s `p_public`); older ones stay the admin's. Migration
  `20261108120000_feedback_status.sql` (`set_feedback_done` kept for older apps).

### Changed
- Política de Privacidade (2026-11-08): what everyone sees of errors and suggestions.

## [0.87.0] — 2026-11-08

### Added
- Inventários has two tabs, Por fazer and Feitos (`ResponsiveTabs`, which now takes a
  `floatingActionButton`). Level 3 and up (`StoreAccess.canPlanInventories`; anyone with no
  store) plans an inventory to do: name, code and an optional date (`InventoryService.plan`;
  `Inventory.plannedAt`/`plannedBy`/`dueDate`). It is listed, due first and "Atrasado" once
  the date passes, until anyone marks it Feito with who did it and the value
  (`markDone`), then it is in Feitos and the Histórico like any other. Those still to do
  (`isToDo`) are left out of `history()`. Not checked by the server. Tutorial step, demo rows.

## [0.86.0] — 2026-11-08

### Added
- Listas 2.0 → Automáticas: each send records, besides the artigos on the list (`value`), how
  many were left por tratar and how many were sem stock (`Auto2Entry.porTratar`/`semStock`,
  0 on older rows; `tratados` is the difference). Neither can exceed the total. Both are kept
  as drafts like the total, and shown in the WhatsApp message (`auto2Message`), in Histórico
  (Automáticas 2.0 and Tudo, `auto2Summary`) and in its search. The demo has some.

## [0.85.3] — 2026-11-08

### Changed
- Erros e sugestões is a button on Home and in the side menu (`feedbackDestination`, not in the
  demo) instead of Definições; for the admin its app bar opens the ones received.
- Listas 1.0 left Home and the side menu: it opens from Definições → Funções antigas
  (`legacyListsDestination`). The computer's dashboard still shows its Abertura panel.
- Tutorial: Início, Listas 2.0 and Listas 1.0 say where these are now (versions raised).

## [0.85.2] — 2026-11-08

### Fixed
- Erros e sugestões (the admin's inbox) reads the list again every 30 seconds while open and
  when the app comes back, so new ones show without reloading; Home's Administração card does
  the same every minute, and keeps its counts when a read fails offline.

## [0.85.1] — 2026-11-08

### Changed
- Listas 2.0 → Automáticas: the section is picked from chips (each showing its count, if any)
  and its count typed in the one field at the top, with the send button beside it, so nothing
  needs scrolling.

### Fixed
- Listas 2.0: a count typed and not yet sent (each Automáticas item, the Visível) is kept on the
  device (`SettingsService.draft`) until it is sent, so leaving the app or being interrupted
  loses nothing.

## [0.85.0] — 2026-11-08

### Added
- Erros e sugestões (the admin's inbox): "Exportar tudo" in the app bar shares every error
  report and suggestion as one plain text file (`feedbackExportText`: those still to deal with
  first, then those dealt with, each with who sent it, the store, when, the version and
  platform), through the new `shareTextFile`.

## [0.84.5] — 2026-11-04

### Changed
- Política de Privacidade (version 2026-11-04): says the admin sees every account's email,
  store, linked person, creation date and last sign-in (Administração → Contas), and that
  removing an account deletes the email, password and membership while the profile and the
  work records stay with the store.

## [0.84.4] — 2026-11-04

### Changed
- Faster as the history grows: `LocalCollection` keeps each row decoded once (dropped when it
  is written), so `where`, `firstWhere` and `deleteWhere` test those and only build the rows
  they return, and sync (`applyRemote`'s key index, `toPush`) no longer decodes every row of a
  collection on each run. Reads still return new objects.
- At startup, from 1000 rows the JSON is decoded in a background isolate (`compute`), so the
  app doesn't freeze while a long history loads.
- The website is built with `--wasm` (Skwasm renderer, Dart compiled to WebAssembly);
  browsers that can't run it load the JavaScript build, as before.

## [0.84.3] — 2026-11-04

### Changed
- The website's icons (favicon, `web/icons/`, used when it's installed or added to the home
  screen) are the phone's: the white tick on green, generated from `assets/icon/icon.png` by
  `flutter_launcher_icons` (its new `web` section), instead of Flutter's default logo.

## [0.84.2] — 2026-11-04

### Changed
- Criar conta with a disposable email shows an "Email não aceite" popup, before the Política de
  Privacidade: the app asks `email_domain_blocked` (callable by anon since
  `20261104160000_email_domain_blocked_api.sql`; a yes or no, the list stays unreadable). When
  it can't ask, the server's refusal shows the same popup.

## [0.84.1] — 2026-11-04

### Changed
- Disposable (temporary) emails can't make an account: the `refuse_blocked_email` trigger on
  `auth.users` (`20261104150000_blocked_email_domains.sql`) refuses a new account, or a change
  of email, whose domain is in `blocked_email_domains` (en2ch, mailinator, yopmail,
  guerrillamail, temp-mail... an entry without a dot blocks that name under any ending). The
  app shows "Não são aceites emails temporários. Use outro email." Existing accounts stay.

## [0.84.0] — 2026-11-04

### Added
- Administração → Contas: the admin removes an account (the bin beside it, confirmed), through
  the new `admin_delete_account` RPC (`20261104120000_admin_delete_account.sql`). Its
  memberships and store-change request go with it; the store's data, its Person included,
  stays. Never the admin's own account or another admin's.

## [0.83.2] — 2026-11-04

### Changed
- Tarefas → Semanais: the Verificar tasks are now called "Verificar 1ª Sheet" and
  "Verificar 4ª Sheet".

## [0.83.1] — 2026-11-04

### Changed
- Diárias → Validades (Manhã and Noite) no longer lock when their window ends: once open, a
  part can be marked Feita until the service day ends at 05:00, so a check done but not
  ticked in time can be ticked later. It stays in "Por fazer" until marked. The Tarefas
  tutorial (version 3) says so.

## [0.83.0] — 2026-11-04

### Added
- Diárias → Lista Visível: ticked once a Listas 2.0 Visível is saved that day (itens picados
  and who underneath); until then it is pending, also on the Hoje card.
- Diárias → Lista Automática: only a counter of the Listas 2.0 Automáticas sent that day,
  never ticked and never pending.
- Both show in Histórico → Tarefas (the counter as its own line and in the WhatsApp summary);
  the Lista Visível also counts in Tudo. The Tarefas tutorial (version 2) mentions them.

## [0.82.0] — 2026-11-04

### Removed
- Lista de Abertura, Relatório das Listas, Lista Visual and Lista Automática are no longer
  daily tasks: gone from Tarefas → Diárias, the Hoje card's "Por fazer", and Histórico's
  Tarefas and Tudo counts. The lists themselves stay in Listas 1.0 and Histórico.
- The Lista Visual goal in Definições (Objetivos Diários), which only fed that tick. The value
  stays in backups.

## [0.81.0] — 2026-11-04

### Added
- Listas 2.0 → Visível: like 1.0's Visual without Quebra and Benefício. Type the itens picados
  counted going round the store, then Finalizar: who did it (and the day, when it was
  another), saved to the history, WhatsApp, and the field clears. Meant once a day after a
  round of Automáticas but never locked; a card shows today's total and each one done. Each is
  a `Visivel2Entry`.
- Histórico → Visível 2.0 (grouped by day; swipe to resend or delete), also in Tudo. The demo
  has one, and the Listas 2.0 tutorial (version 3) explains the order: Automáticas of every
  item, a Visível, then Automáticas all day.

## [0.80.0] — 2026-11-04

### Changed
- Listas 2.0 → Automáticas now works like 1.0: the check sends the item (who did it, the day
  when it was another, WhatsApp), saves it to the history and clears the field for the next
  one. Nothing stays ticked. `Auto2Entry` is one row per send (`createdAt`, item, value, who),
  with no per-day key; the 0.79.0 per-day ticks are gone (unreleased).

### Added
- Histórico → Automáticas 2.0: every item sent, searchable, swipe to resend or delete; also
  in Tudo.

## [0.79.0] — 2026-11-04

### Added
- Listas 2.0 → Automáticas: twelve items (Mercearia, Pet Food, Bebidas, Vinhos e Destilados,
  Detergentes, Produtos Pessoais, Bazar, Leite e Ovos, Congelados, OPLS, F&V (NÃO USAR), Não
  Sortido), each with a number and a check. Ticking one asks who did it (and the day, when it
  was another), saves it for the service day and offers a WhatsApp message. Tapping the check
  again unticks it. Each item is its own `Auto2Entry` row, keyed online by item and day, so two
  phones ticking different items don't overwrite each other. The demo has a few ticked, and
  the tutorial's Listas 2.0 section (version 2) shows it.

## [0.78.3] — 2026-11-04

### Changed
- Listas 2.0 has two sections, Automáticas and Visível, as tabs (side by side on a wide
  screen); both say "Em breve" until their lists are added. The tutorial's Listas 2.0 sketch
  shows them.

## [0.78.2] — 2026-11-01

### Fixed
- The website stopped at "Erro ao iniciar a aplicação" (incorrect MIME type) once
  `web/.htaccess` replaced the host's own: it now also serves `.wasm` as `application/wasm`.

## [0.78.1] — 2026-11-01

### Fixed
- The website showed the old app after an update: the host told browsers to keep
  `main.dart.js` for 7 days, and its name never changes. `web/.htaccess` (copied into
  `build/web/`) makes them check for a new copy of the html, js, json and wasm files.

## [0.78.0] — 2026-11-01

### Added
- **Administração**, for the app's admin (Home card and Definições): one page for every store.
  Pedidos lists the requests to join every store, grouped by store, to approve or refuse right
  there, with links to Mudanças de loja and Erros e sugestões and their counts; Lojas lists
  every store with its accounts, people and pending requests, and opens one to see its people
  (team, função, number, linked account) and its accounts; Contas lists every account with its
  store, linked person, whether it waits for approval and its last sign-in, searchable. New
  admin-only RPCs `admin_summary`, `admin_join_requests`, `admin_stores`, `admin_accounts` and
  `admin_store_people` (`20261101150000_admin_overview.sql`); `approveJoin` / `refuseJoin`
  take any store for the admin.

### Changed
- Home's admin card ("Administração": pedidos para entrar in every store, mudanças de loja,
  erros e sugestões) replaces the separate transfer and feedback cards; the admin no longer
  gets the current store's "pedidos para entrar" card, which it covers. Definições →
  "Erros e sugestões recebidos" became "Administração".

## [0.77.0] — 2026-11-01

### Added
- **Reportar erro ou sugestão** (Definições): anyone signed in picks Erro or Sugestão and writes
  a message to the app's admin, sent with their account, store, app version and platform. Only
  the admin reads them: a new online `feedback` table with no policies, written through
  `send_feedback` and read through `feedback_list`, `set_feedback_done` and `delete_feedback`
  (`20261101120000_feedback.sql`, admin only). The admin sees them in Definições → "Erros e
  sugestões recebidos" (still to deal with first, then Tratados; mark dealt with, reopen,
  remove) and a count of those still open on Home. Not shown in the demo. The Política de
  Privacidade (version 2026-11-01) says what is kept and that only the admin sees it.

## [0.76.0] — 2026-11-01

### Added
- **A "Novidades" popup after an update**: the first time Home opens on a new version, a
  dialog lists what changed since the version last seen (every version missed, newest first),
  in plain words from `lib/models/release_notes.dart`. Only versions with notes there show it,
  so small fixes don't interrupt. Closing it ("Entendido") marks it seen on the device and,
  signed in, on the account (user metadata `release_notes_seen`), so it shows once per account
  across the phone and the web. Nothing on a first install or in the demo; an install that
  used the app before counts as having seen up to 0.75.1, so everyone gets this version's
  notes (Documentos, Listas 1.0 / 2.0, Feita / Não feita).

## [0.75.1] — 2026-11-01

### Changed
- **Listas Legacy is now Listas 1.0**: on Home, the side menu, the lists page, Listas 2.0's note
  and the tutorial (whose Listas section shows again in "Novidades").

## [0.75.0] — 2026-11-01

### Added
- **Documentos**, a new Home button (and side-menu entry): PDF documents for every store, opened
  in the app (scroll between pages, pinch to zoom; `pdfrx`, on the phone and the web). The app's
  admin adds them ("Adicionar PDF", up to 50 MB), renames and removes them; everyone else only
  reads. They live online in the new `documents` table and private `documents` bucket
  (`20261101090000_documents.sql`), readable by the admin and any approved store member. The
  list is kept on the device and each PDF is saved the first time it is opened, so both work
  offline; PDFs of removed documents are dropped. The demo has two example documents.
- A Documentos section in the tutorial; Início's step lists the new button.

## [0.74.1] — 2026-11-01

### Changed
- **A "BETA" tag beside the app's name**: in Home's bar, the computer's side menu, the
  presentation page's top bar and the demo banner.

## [0.74.0] — 2026-11-01

### Added
- **Listas 2.0**, a new Home button (and side-menu entry) for the store's new lists. Empty for
  now ("Em breve"): the new system's lists will go there.
- **The tutorial is split by section** (Início, Tarefas, Listas 2.0, Listas Legacy, Camiões…),
  each with a version. When a section changes, its version goes up and Home shows a
  "Novidades" card ("Mudou: …") with just those pages, as if they had never been seen.
  Definições → Tutorial (and the side menu) lists the sections, with "Novo" on the changed
  ones, and "Ver tudo". Whoever finished the old tutorial now sees Início, Listas 2.0 and
  Listas Legacy again.

### Changed
- **The old lists moved to Listas Legacy** (Abertura, Automáticas, Relatório Dia Anterior,
  Visual), unchanged and still used by other stores. The computer's dashboard opens the
  Abertura panel there.

## [0.73.0] — 2026-11-01

### Added
- **Tasks have two markers, ✓ Feita and ✗ Não feita**, in Diárias, Semanais and
  Personalizadas: only one can be ticked, and either one closes the task for that day (or
  week). Não feita asks who and which day, then for a reason (required); the card shows
  "Não feita: <motivo>" in red with the names, and WhatsApp gets "❌ Tarefa não feita: … —
  <motivo>". A Validades window that has closed can still be marked Não feita.

### Changed
- A task marked Não feita no longer counts as pending on Hoje. The Histórico shows it with the
  reason and counts the não feitas; its WhatsApp summary marks them ❌ and open tasks ⬜.
- The demo has an example, and the tutorial's "Marcar uma tarefa" shows the two markers.

## [0.72.1] — 2026-11-01

### Fixed
- **The tabs in Avisos (Recebidos, Enviados) were hard to read** on the black app bar: every
  tab bar in an app bar is now white on black, from one shared widget.

## [0.72.0] — 2026-11-01

### Added
- **The app on a computer uses the whole window**: a side menu on the left with Início, every
  page, Avisos, Definições and Tutorial (the store's name and the version on top, the open page
  highlighted), and the page in the rest of the width.
- **Home is a dashboard on a computer**: the cards and Hoje on the left, and the Tarefas
  diárias and the Lista de Abertura open beside them, to tick and send right there.

### Changed
- On a computer, Tarefas, Listas and a person's page show their tabs side by side; Pessoas,
  Inventários and Pedidos are in columns; Informações in two columns, opened; the camião form in
  two columns. Forms and text pages keep a readable width. The phone is unchanged.

## [0.71.1] — 2026-11-01

### Changed
- **The tutorial is more detailed**: 13 pages, each with a sketch of the screen and numbered
  steps that match the numbers on it (the service day, the ecrã inicial, the Hoje card, marking
  a task, Abertura and Automáticas, Relatório and Lista Visual, receiving a camião, Inventários
  and Pedidos, Pessoas, Informações, Histórico, Avisos, Conta e sincronização), with tips where
  useful.

## [0.71.0] — 2026-11-01

### Added
- **Tutorial**: a few pages showing how the app works (Hoje, Tarefas, Listas, Camiões,
  Inventários e Pedidos, Pessoas e Informações, Histórico, Conta e sincronização). Home shows a
  "Primeira vez na aplicação?" card until the tutorial is finished or the card closed; it can
  be seen again in Definições → Tutorial.
- **The app's version** shows next to the title on Home.

## [0.70.3] — 2026-10-31

### Changed
- The presentation page's footer says "© 2026 Gonçalo Canha" (the year range grows on its
  own).

## [0.70.2] — 2026-10-31

### Fixed
- **The demo didn't start on the website** ("no such vfs"): the browser's in-memory SQLite
  needs a file system registered before opening a database; the demo now registers one kept in
  memory.

## [0.70.1] — 2026-10-31

### Changed
- **The presentation page is now a landing page**, using the computer's whole width: a hero
  with the headline "O dia da loja, das 5h às 5h." and a "Hoje na loja" panel showing a day at
  the store as a timeline; the features in three columns; "Como começar" in three numbered
  steps; a black closing band with the demo. Headlines in Roboto Condensed (bundled).
- **The app on a computer**: every page sits in a centred column instead of stretching across
  the screen, and Home's buttons go four across.
- **The light theme is the default** (a theme chosen in Definições is kept).

## [0.70.0] — 2026-10-31

### Added
- **Presentation page on the website**: a visitor who isn't signed in first sees what the app
  does, how to start (account, store code, approval), and three ways in: Experimentar a demo,
  Criar conta, Entrar. Signed in without a store still opens Conta; the phone app is unchanged.
- **Demo**: the real app on an invented example store (people in every role and team, today's
  tasks half done, camiões, inventários, pedidos, Informações, avisos), with dates around
  today. Everything works, but it lives only in the browser's memory: nothing is saved,
  nothing goes online, reloading starts afresh. A bar at the top says so, with Sair and Criar
  conta; Definições hides the account and data copies.

### Changed
- `sqlite3` is now a regular dependency (the demo's in-memory database on the web), and
  `shared_preferences_platform_interface` is added (its in-memory preferences).

## [0.69.1] — 2026-10-31

### Fixed
- **A "Visto" could overwrite someone else's**: the server took an AvisoVisto's key from the
  app without checking it against its aviso and person. Migration
  `20261031233000_aviso_visto_key` binds the key to them and never replaces another person's
  row. Run it in Supabase after `20261031230000_avisos`.

## [0.69.0] — 2026-10-31

### Added
- **Avisos**: short notices inside the app (no phone notifications). From Segunda Linha /
  Supervisor up, "Novo aviso" sends one to whole teams or chosen people among those one is
  responsible for. Recipients see it at the top of Home until they tap "Visto" (7 days at
  most); the Avisos screen keeps 30 days of received and sent avisos, and the sender sees who
  has seen each and can delete it. Only the sender, the recipients and the admin can read an
  aviso. The Política de Privacidade lists them.

Run migration `20261031230000_avisos` in Supabase before using this version with a store.

## [0.68.0] — 2026-10-31

### Changed
- **Roles on five levels of authority** instead of "Chefe"/"Membro" and the Gerência team:
  Operador (1), Segunda Linha and Supervisor (2), Chefe de Secção (3), Gestor de Área and
  Secretária de Loja (4, Gerência only), Gerente de Loja (5, Gerência only). Each person has
  one role, chosen in the person form ("Função"), shown as their badge and in Conta. Pessoas
  lists each team from the highest level down; search finds a role.
- **Who does what follows the level.** A Chefe de Secção sees the whole profile of, plans the
  folgas of and asks for updates from their team; a Gestor de Área or Secretária de Loja does
  that for every team but Gerência; the Gerente de Loja for everyone. Changing someone's team
  or role needs a higher level than theirs, and only roles below one's own can be given (the
  Gerente can hand over theirs). Join requests are approved from level 3, members managed
  from level 4.
- People saved before this version keep what they had: Gerência's chefe becomes Gerente de
  Loja, the rest of Gerência Gestor de Área, the other chefes Chefe de Secção (Livre Serviço:
  on their turno), and Supervisor / Segunda Linha keep their tag as their role.
- The Política de Privacidade says who sees the whole profile now.

### Added
- **A Chefe de Secção (and up) adds and removes people** in the teams they reach; a removed
  person's account leaves the store. Removing everyone at once stays the admin's.

Run migration `20261031220000_authority_levels` in Supabase before using this version with a
store.

## [0.67.1] — 2026-10-31

### Added
- **Design for authority levels** (`docs/superpowers/specs/2026-10-31-authority-levels-design.md`):
  one role per person (Operador, Segunda Linha, Supervisor, Chefe de Secção, Gestor de Área,
  Secretária de Loja, Gerente de Loja) on five levels, replacing chefe slots and Gerência as
  the source of permissions. No app change yet.

## [0.67.0] — 2026-10-31

### Removed
- **People's phone numbers.** Gone from the person form, the person page (no more call
  button), the WhatsApp registration form and the database: migration
  `20261031200000_no_phone_birthday_only` erases the ones saved and a trigger keeps any from
  coming back. (Contactos Úteis in Informações keep theirs.)

### Changed
- **Birthday instead of date of birth**: only the day and the month ("Aniversário"), no year.
  Saved dates of birth become birthdays, on the phone, online and in backups; "Faz anos" and
  the Hoje card work as before. Backups only carry what the app keeps.
- The Política de Privacidade says so.

## [0.66.2] — 2026-10-31

### Changed
- Política de Privacidade complete: the data is kept in Supabase's West EU (Ireland) region,
  under the legitimate interest in organising the store's work (which anyone may object to).

## [0.66.1] — 2026-10-31

### Changed
- Política de Privacidade: the responsible person and the privacy contact are filled in.

## [0.66.0] — 2026-10-31

### Added
- **Política de Privacidade**: what the app keeps, why, who sees it, where, for how long and
  how to exercise data rights. "Criar conta" opens it first and only goes on with "Li e
  aceito" at the end of the text; the account records the version and when it was accepted.
  Always available in Definições. (The responsible person, contact and Supabase region are to
  be filled in.)

## [0.65.0] — 2026-10-31

### Added
- **One store per person; moves through the admin** (migration
  `20261031180000_store_transfers`). Everyone but the admin belongs to one store, which opens
  on its own at sign-in; they can't join or be added to another. Conta → "Pedir mudança de
  loja" asks the admin, with a note saying where to (it can be withdrawn). The admin sees the
  requests on Home ("N pedidos de mudança de loja"), picks the store and moves the person: the
  account and the profile go to the new store, the history stays in the old one, and the
  person's phone follows by itself. "Mudar de loja" is now only for the admin.

## [0.64.0] — 2026-10-31

### Changed
- **The website opens on Conta**: sign in and choose the store first; Home shows once connected
  (and approved). Leaving the store or signing out goes back there. The phone still works
  without an account.

### Removed
- The weekly reminder to export a backup, and the "Sincronizar agora" button: the data syncs on
  its own. Exporting and importing the file stays in Definições.

## [0.63.2] — 2026-10-31

### Changed
- Pessoas: the admin sees the store's name under each person's name.

## [0.63.1] — 2026-10-31

### Fixed
- **Switching stores no longer mixes them.** Choosing a different store used to keep the
  previous store's data on the phone and merge it into the new one. Now that data leaves the
  phone (it stays in its store) and the new store's comes down; if the previous store still
  has changes not sent, the switch is refused until they are. "Mudar de loja" tries one last
  sync first. Data from before any store still joins the first one.

## [0.63.0] — 2026-10-31

### Removed
- **Store owners.** The app's admin creates stores ("Criar loja" only shows for them) and is the
  only one who may "Apagar Todos os Dados" while syncing or see and edit everyone's data
  everywhere. Gerência now shares and resets the join code and adds, links and removes members
  in Membros; members can only change which person an account is (never a role). Migration
  `20261031150000_no_store_owners` (existing owners become members).

## [0.62.5] — 2026-10-31

### Fixed
- A member could push someone's row with a time in the future, changing nothing but making
  every real edit after it lose (last write wins). A push with no field the caller may change
  now leaves the row alone, and a person is never saved later than the server's clock.

## [0.62.4] — 2026-10-31

### Fixed
- An account not linked to its person (added by email) couldn't be linked to a chefe or to
  Gerência at all: now the owner does it in Membros → "Ligar a uma pessoa", and the message a
  member gets says so.

## [0.62.3] — 2026-10-31

### Changed
- **Profiles follow who may see and edit them.** The person form locks what this account can't
  change (each person their name, photo, phone, birth date, género and notes; chefes their
  team's folgas and ausências; Gerência those, the team, chefe, turno and tags; the owner and
  the admin everything) and hides personal fields it can't see. Editar only shows when
  something can be changed; only Gerência, the owner and the admin add people, and only the
  owner and the admin remove them. Signed out, nothing changes.
- **Pedir atualização** on a person's page (their chefe, Gerência, the owner): they see
  "Atualize o seu perfil" on Home, with who asked, until they save their profile.
- Gerência can also set a person's turno (with the team).

### Fixed
- The person page threw an error when a person was saved while it was open.

## [0.62.2] — 2026-10-31

### Added
- `StoreAccess` says who sees and edits each part of a profile, the same rules as the
  database; a person can be asked to update their profile (`profileUpdateRequestedAt`/`By`),
  which they answer by saving it. The screens follow in the next version.

## [0.62.1] — 2026-10-31

### Changed
- **Sync pulls through `pull_records`**: people come as this account may read them. A phone
  that kept everyone's details whole from before pulls everyone again, once, and keeps only
  what it may see; so does a phone whose account is promoted, demoted or moved team (checked
  after syncs, at most every 10 minutes).

## [0.62.0] — 2026-10-31

### Added
- **People's personal data by hierarchy** (database, migration `20261031120000_person_access`).
  Everyone in a store reads others' name, photo, género, date of birth and role; the rest of a
  person is read only by themselves, the chefe de secção of their team, Gerência, the owner and
  the app admin. The app pulls through `pull_records`, which hides the rest; a plain select
  (and Realtime) doesn't give those rows out. Each field of a person is saved only from someone
  who may edit it: the person their name, photo, phone, birth date, género and notes; their
  chefe their folgas and ausências; Gerência those and the roles; the owner and the admin
  everything. A copy without the hidden fields, pushed back, wipes nothing. Only Gerência, the
  owner and the admin add people; only the owner and the admin delete them. The app follows
  in the next versions.

## [0.61.0] — 2026-10-31

### Removed
- **Horários.** The monthly shift sheet (screen, import/export, codes) is gone: it showed
  everyone's folgas and absences. Who's off comes from each person's folgas and ausências;
  "A trabalhar agora" (Hoje card, task picker) and "Hoje · 07:00–15:00" in Pessoas come from
  each person's own entrada and saída. Older backups with a "horarios" section still import
  (it is ignored).

## [0.60.2] — 2026-10-31

### Changed
- **Asking to join a store** in the app: "Entrar com código" now sends a request; Conta shows
  "Pedido enviado" (Verificar, Cancelar pedido) and nothing of the store reaches the phone
  until it is approved. "Não estou na lista" asks for the name instead of a form: whoever
  approves adds the person. Once approved, "Verificar" syncs and opens the profile.
- **Pedidos para entrar** in Membros (and a count on Home) for chefes, Gerência and the owner,
  to approve or refuse. Members no longer have roles to choose: "Só leitura" is gone.
- "O meu perfil" only lets a member pick themselves from the list; someone missing asks
  Gerência.

## [0.60.1] — 2026-10-31

### Fixed
- A member could take a chefe's or Gerência's access by linking their account to that person.
  Now a member links themselves only once, and never to a chefe or to Gerência (that goes
  through an approver, or the owner); the owner and the admin still link freely.

## [0.60.0] — 2026-10-31

### Added
- **Joining a store waits for approval** (database). Joining with the code now sends a request
  (with the person picked, or a typed name for someone not in the list); until a chefe de
  secção, a member of Gerência, the owner or the app admin approves it, the requester sees
  nothing of the store. Approving a typed name creates that person. Requests can be refused,
  or cancelled by whoever sent them.
- **App admin**: accounts in `app_admins` own every store. "Só leitura" members become normal
  members. Migration `20261031090000_join_approval_admin`; the app follows in the next version.

## [0.59.2] — 2026-10-30

### Docs
- Design for store access: join approval by chefes and Gerência, personal data visible by
  hierarchy, a single app admin, and removing Horários
  (`docs/superpowers/specs/2026-10-30-store-access-design.md`).

## [0.59.1] — 2026-10-30

### Changed
- **"Quem é você?" shows only names and numbers.** Before joining, the list of the store's
  people shows each one's collaborator number (searchable) instead of their team, and the
  database sends nothing else about them (migration `20261030210000_unlinked_people_number`).

## [0.59.0] — 2026-10-30

### Added
- **Joining a store with its code.** The owner sees the store's code in Conta → Membros (copy
  it, or make a new one so the old stops working). Someone signed in taps "Entrar com código",
  picks who they are in the store's list of people (only those without an account show) or
  "Não estou na lista", and joins with Edição; then their person form opens to correct or
  complete it.
- **"O meu perfil"** in Conta: each account is linked to one person in the store (never two
  accounts to the same person), and opens that person's page. Members added by email say who
  they are there. Membros shows each account's person, and the owner can unlink one.
- Run the new `supabase/migrations/20261030190000_join_code_profiles.sql` in the SQL Editor.

## [0.58.1] — 2026-10-30

### Changed
- What another device saves in the store shows up within a couple of seconds instead of up to
  a minute (Supabase Realtime), and the app also syncs as soon as it is opened again.

## [0.58.0] — 2026-10-30

### Added
- **The app runs in a browser**, from the same code: `flutter build web` and put `build/web` on
  any static host. Data, photos and backups work there as on the phone; with an account, the
  browser and the phones share the store's data.
- Photos of people and Informações are shared with the store: they are sent online with each
  sync, and another device downloads one the first time it shows it.

### Changed
- Photos are kept inside the app's database instead of as separate files; the ones already
  on the phone are moved in at the first start of this version.
- In a browser, the backup and horários exports download a file, and WhatsApp opens WhatsApp
  Web in a new tab.
- The web page is called "Livre Serviço Companion", in Portuguese.

### Other
- The online database gets a private `photos` bucket, one folder per store, readable by its
  members and writable by editors and owners
  (`supabase/migrations/20261030170000_photos_bucket.sql`: run it in the SQL Editor).

## [0.57.0] — 2026-10-30

### Added
- **Conta e Sincronização** (Definições): optionally sign in with an email and password, create
  the store or choose one you were added to, and the app keeps this device's data and the
  store's online copy in step with each other. Without an account it works as before, only on
  this device. Signing out or changing store keeps the data here.
- **Membros**: the store's owner adds people by the email of their account, as Edição (reads
  and changes the data) or Só leitura (only reads), changes their role or removes them.

### Changed
- While syncing, only the store's owner can "Apagar Todos os Dados", since it would empty the
  data on every device.

### Other
- The online database gets `store_member_list`, so the Membros screen can show emails
  (`supabase/migrations/20261030150000_store_member_list.sql`: run it in the SQL Editor).
- Builds read the Supabase project from `.env`: `flutter run --dart-define-from-file=.env`.

## [0.56.17] — 2026-10-30

### Other
- Third step towards the web version: the sync engine, which keeps the app's data and a
  store's online database up to date with each other (pushing what was saved here, pulling
  what other devices saved, the copy saved last winning). Nothing starts it until there is a
  login, so there is no visible change yet.
- A day's tasks and lists, a week's tasks, a custom task's entry for a period and a horário
  month are each one row online, so two devices filling in the same day share it.
- Deleting or replacing a horário month now keeps a deleted marker instead of erasing the row,
  so the delete can reach other devices.
- After importing a backup, the next sync sends everything and fetches the store's data again.

## [0.56.16] — 2026-10-30

### Other
- `pubspec.lock` and the generated plugin files no longer list Isar; they now match the move to
  Drift in 0.56.15, which is now checked: `flutter analyze` is clean and every test passes.
- `web/` has `sqlite3.wasm` and `drift_worker.js`, which the web build needs to open its
  database.
- Tests find SQLite on Linux without the `libsqlite3-dev` package.

## [0.56.15] — 2026-10-30

### Changed
- The app's data is now kept in SQLite (through Drift) instead of Isar, which can't run in a
  browser: the second step towards the web version. **Data saved by an earlier version is not
  carried over on its own:** make a backup (Definições → Cópia de segurança) before updating,
  then import it in this version. Backup files keep the same format, so older ones still
  import. The old database file is left on the phone untouched.

### Other
- Tests for the new database and for reading rows in the old backup format.

## [0.56.14] — 2026-10-30

### Other
- First step towards using the app on the web with an online database: the Supabase schema
  (`supabase/migrations`). Stores, their members (viewer, editor, owner) and every synced row
  as a JSON document, with last-write-wins saving and access rules, checked by tests on an
  in-memory Postgres (`supabase/tests`). The app doesn't use it yet: no visible change.

## [0.56.13] — 2026-10-09

### Fixed
- Receção de Camião: the "Expositores" and "Vasilhame a Enviar" titles no longer push their
  buttons off the right edge on a narrow screen or with a large font size, and the Paletes /
  Mistas / Expositores totals shrink to fit instead of overflowing.

### Other
- Screen tests for saving a camião (who received it, paletes, matrícula; nothing saved when
  empty or with more mistas than paletes) and for sending the Abertura sections one by one
  until the list is complete.

## [0.56.12] — 2026-10-09

### Other
- Libraries updated to their latest versions, among them share_plus (10 → 13) and file_picker
  (8 → 13), which share the backup, the horários and Informações photos and pick the file to
  import. No visible change.

## [0.56.11] — 2026-10-09

### Other
- First screen tests: every screen and tab opens from Home, and the Pessoa form saves what was
  filled in. They run on a real, empty database in a temp folder.

## [0.56.10] — 2026-10-09

### Other
- The Pessoa form and Horários screens are split into smaller files
  (`lib/screens/person_form/`, `lib/screens/horarios/`); no change in the app.

## [0.56.9] — 2026-10-09

### Fixed
- Sending a camião again from Histórico now gives the same message as when it was saved: it
  was missing "Por:" (who received it) and the Vasilhame Enviado list.

## [0.56.8] — 2026-10-08

### Fixed
- The entrada and saída set on a person (e.g. a horário de amamentação) now win over their
  horário code: someone on J74 (09:00–18:00) who leaves at 16:00 shows 09:00–16:00 in Pessoas,
  on their page, in the Hoje card, in Horários (Hoje, the tapped cell and the month's hours) and
  in the task picker. The pausa is kept while it still fits inside.

## [0.56.7] — 2026-10-08

### Changed
- Smoother Pessoas: photos are decoded at the size they're shown (not up to 1024 px for a small
  circle), and whether a photo file exists is checked once instead of on every redraw.

### Fixed
- After changing a person's photo, the old one no longer shows until the app restarts (the new
  photo is saved under the same file name, and the decoded old one is now forgotten).

## [0.56.6] — 2026-10-08

### Changed
- Faster startup: the check that fills in ids on very old rows used to read every row of every
  list at each start; it now runs once (and again after importing a backup, which may be old).

## [0.56.5] — 2026-10-08

### Changed
- The "Hoje" card reads only today's automáticas and camiões and the open pedidos (not every
  one ever saved), and its every-minute refresh recounts shifts and Validades from what it
  already read; it only goes back to the database on a change or when a new service day starts.
- Diárias reads only today's automáticas.

## [0.56.4] — 2026-10-08

### Changed
- Histórico: a change (a list sent, a task ticked) reloads only the open tab; the other tabs
  reload when you open them. The Tarefas tab now also updates when an Abertura, Relatório,
  Visual or Automática changes, not only the Diárias.

## [0.56.3] — 2026-10-08

### Changed
- Histórico opens faster: the Tudo and Tarefas tabs read the Abertura, Relatório, Visual and
  Automáticas lists once and group them by day, instead of four queries per day of history.

## [0.56.2] — 2026-10-08

### Changed
- Faster lookups: finding a day's tarefas, listas and relatório, a week's tarefas, a day's
  automáticas, a custom task's entries and rows by id now use the database indexes instead of
  reading every row.

## [0.56.1] — 2026-10-08

### Changed
- The Pessoas form message says the app is a personal project and that every line is
  optional: fill in only what you want, or ignore the message.

## [0.56.0] — 2026-10-08

### Added
- Pessoas: an "Enviar formulário" button next to + opens WhatsApp with a message asking someone
  new for their primeiro e último nome, nº de colaborador, data de nascimento, telefone, género,
  início no Pingo Doce and início nesta loja, to reply with and be added by hand.

## [0.55.0] — 2026-10-08

### Added
- Dark mode. Definições → Aparência: Automático (follows the phone), Claro or Escuro. The dark
  theme keeps the black app bar, uses lighter greens, and every grey text, line and tinted
  cell (Horários table, warning cards, locked lists) follows the theme. The light theme looks
  as before.

## [0.54.0] — 2026-10-08

### Added
- Birthdays, from the date of birth already on the person page: a pink "🎂 Faz anos" tag in
  Pessoas and on the person page on the day, and an "Aniversários" line on the "Hoje" card with
  today's and the next 7 days' birthdays (everyone in Pessoas). A 29 February birthday shows on
  the 28th outside leap years.

## [0.53.1] — 2026-10-08

### Changed
- From the 25th of the month, when next month's horário hasn't been imported yet (and there are
  horários saved), Horários shows "Falta o horário de novembro de 2026" with an Importar button,
  and the "Hoje" card shows the same line.

## [0.53.0] — 2026-10-08

### Added
- Horários: a "Totais do mês" card with each line's hours at work (without pausas), number of
  turnos and days of each ausência (Folga, Férias…), beside the person's contracted hours a
  week when Pessoas has them.
- Horários: two rows under the month table count how many people work each day de dia and de
  noite.

## [0.52.0] — 2026-10-08

### Added
- Search in Histórico: the 🔍 button opens a search field that filters the open tab, ignoring
  accents and capitals. Every word must match: names, matrícula, fornecedor, pedido nº,
  inventory name and code, expositores, the numbers shown and the date ("8/10/2026", "8 de
  outubro", "quinta").

## [0.51.0] — 2026-10-08

### Added
- The "Quem concluiu?" picker starts with an open "A trabalhar agora" section: the Livre Serviço
  people inside their horário shift right now (when the date is today's service day).
- From 19:00 to 05:00 the picker opens Livre Serviço · Noite instead of · Dia.
- People working on the chosen day show their shift ("22:00–07:00") instead of the nº de
  colaborador.

## [0.50.0] — 2026-10-08

### Added
- A "Hoje" card at the top of the home screen for the service day: who of Livre Serviço is on
  shift right now and how many work de dia / de noite today (from the horário), the daily tasks
  still to do (Validades only while its window is open), late pedidos and today's camiões with
  their paletes. Each line opens its page; the card updates as things change and every minute.

## [0.49.4] — 2026-10-08

### Changed
- Internal: the Histórico screen is split into one file per tab (`lib/screens/historico/`) and
  the Receção de Camião form into the form plus its paletes, expositores, totals and vasilhame
  pieces (`lib/screens/truck_form/`). No visible change.

## [0.49.3] — 2026-10-08

### Changed
- The vasilhame list comes filled in with the 27 items of the Jerónimo Martins "Acessórios
  Transporte" sheet (paletes, meias paletes, rolls, skates, carros, caixas), each with its SAP
  code and EAN barcode. It is used until a non-empty list is imported through the backup file,
  and shows in the backup's "vasilhame" section for editing.

## [0.49.2] — 2026-10-08

### Changed
- Pessoas shows only the times of today's shift ("Hoje · 07:00–16:00"), without the horário
  code; the code stays on the person page and the Horários page.

## [0.49.1] — 2026-10-08

### Changed
- Pessoas no longer shows the nº de colaborador under each name; it stays on the person page
  (and searching by it still works).

## [0.49.0] — 2026-10-08

### Added
- Horários for Livre Serviço, kept as a JSON file you export, edit (by hand or with Claude) and
  import: the shift codes with their times, the absence codes (FO, F, A, LP) and, per month, one
  line of codes per person. Importing replaces only the months in the file, so months build up;
  `null` deletes a month. Lines are checked (days in the month, known codes) before anything is
  saved, and names are matched to Livre Serviço people (full name, first and last name, or a
  unique first name); unmatched names are listed.
- Horários page (home): who works today (Dia and Noite, with times) and who is off; the month as
  a read-only grid like the paper sheet, starting at today; the codes used that month.
- Pessoas shows "Hoje · H73 · 07:00–16:00" for people on a shift today; the person page gets
  a Horário block with the next 7 days.
- The codes table comes filled in from the store's sheet, plus W82 (22:00–07:00, pausa
  03:00–04:00) and W3 (22:00–02:00). The horários travel in the full backup too.

### Changed
- Folga, Férias, Ausência and Parentalidade now come from the horário on days that have one (an
  ausência entered in the app still wins; months without a horário use the fixed folgas), in
  Pessoas, the person page and the task picker.

## [0.48.0] — 2026-10-08

### Added
- The vasilhame list lives in the app and travels in the backup file: export, edit its
  `"vasilhame"` section by hand (`{"name", "code"?, "ean"?}` per item), import. A file without
  that section leaves the current list alone; an item without a name stops the import before
  anything changes. The bundled `assets/vasilhame.json` is gone.
- The backup now also carries Pedidos, Tarefas Personalizadas (and their completions) and the
  Lista Visual goal; "Apagar tudo" clears Pedidos and Tarefas Personalizadas too.

### Changed
- The backup file is written indented, one value per line, so it can be edited by hand.
- Import errors show what is wrong in the file (for a JSON typo, its line), for longer.
- Importing an older backup keeps any collection the file doesn't have instead of emptying it.

## [0.47.0] — 2026-10-08

### Added
- Informações entries can be edited, pinned to a new Afixadas card at the top, shared (WhatsApp
  text, or the share menu when they have photos) and carry photos from the camera or gallery,
  shown as thumbnails that open full screen. Tapping an entry offers these actions.
- Contactos Úteis has groups you create (e.g. Fornecedores); each contact has name, phone,
  email and note, with call, WhatsApp and email buttons. Tapping a group renames it. The old
  Responsável de Loja and Suporte Técnico contacts become groups of those names.
- Phone numbers inside any Informações text are tappable to call.

### Fixed
- Deleted Informações entries no longer stay on the page greyed out.

## [0.46.2] — 2026-10-08

### Changed
- A pedido is a form: Novo asks for the número (required), fornecedor and data prevista, and
  "Criar pedido" saves it. An open pedido shows the same form, saving each change as it is made,
  and Finalizar closes it without asking for the número again. Cancelling Novo no longer leaves
  an empty pedido behind. The número shows on open pedidos in the list.

## [0.46.1] — 2026-10-08

### Changed
- A ♂ / ♀ symbol follows the name in Pessoas and on the person page when the género is set.

## [0.46.0] — 2026-10-08

### Changed
- Abertura and Automáticas are sent one section at a time (Congelados, OPLS, Não Perecíveis),
  each with its own "Quem fez?" and WhatsApp message; the Finalizar buttons are gone.
- The Lista de Abertura finalizes itself once all three sections are sent (ticking it in
  Tarefas → Diárias); the last message adds the total. Each section shows who sent it, here and
  in Histórico.
- Each Automáticas send saves a list with just that section; Lista Automática in Diárias is done
  as soon as any section was sent that day.

## [0.45.0] — 2026-10-08

### Added
- Automatic blue tags from the Pingo Doce start date: "Em formação" in the first month, then
  "Novo" or "Nova" until six months. Shown next to the role tags in Pessoas, on the person page
  and in the task picker; searching Pessoas for "formação" or "novo" finds them.
- Optional Género (Masculino / Feminino) on the person form, used to write "Nova" for women
  ("Novo" when not set).

## [0.44.1] — 2026-10-08

### Changed
- Verificar 1ª and Verificar 4ª are due on Tuesday (terça-feira) instead of Monday; they only
  turn red as late from Wednesday.

## [0.44.0] — 2026-10-08

### Added
- Verificação de Validades is split in two daily tasks, each with its own count and people:
  Validades · Manhã (05:00–14:00) and Validades · Noite (19:00–05:00). Each can only be ticked
  while its window is open; under the name it says "Aberta até às 14h", "Abre às 19h", or "Não
  feita" in orange once the Manhã closed undone. Histórico and the person page list both.
  Verificações saved before show as Manhã.

## [0.43.3] — 2026-10-08

### Changed
- Tarefas Diárias, Semanais and Personalizadas are now one Tarefas page with a tab each; home has
  a single Tarefas button. A new personal task is added with the + button on the Personalizadas
  tab.

## [0.43.2] — 2026-10-08

### Changed
- The camião type is now only Perecíveis or Não Perecíveis; Congelados is just a departamento.
  A camião saved as Congelados shows without a type.

## [0.43.1] — 2026-10-08

### Changed
- Congelados is a departamento again in Adicionar, after Bazar.

## [0.43.0] — 2026-10-08

### Added
- Receção de Camião starts by choosing the type of camião: Congelados, Perecíveis or Não
  Perecíveis. It shows at the top of the form (tap to change), in Histórico, on the person page
  and in the WhatsApp message.
- Expositores: lines of Quantidade and Conteúdo / marca ("3 · Coca-Cola"), counted in the totals
  card, listed in Histórico and in the WhatsApp message.

### Changed
- Paletes are counted per departamento: DPH, Mercearia, Bebidas, Bazar, Charcutaria, Iogurtes,
  Meal Solutions, Talho, Peixaria, Bem Estar, Padaria, Fruta and Prodout. Camiões recorded
  before keep their old categories.
- A camião can be saved with only expositores.

## [0.42.1] — 2026-10-08

### Changed
- Someone on férias, baixa, formação or another ausência gets an orange tag with its type next
  to their role tags, in Pessoas, on their page and in the task picker (for the chosen day); the
  orange text under the name now just says until when ("até 14/10"). A folga gets no tag.

## [0.42.0] — 2026-10-07

### Added
- Planning for each person: hours per week, entrada and saída times, weekly folgas, and
  ausências (Férias, Baixa, Formação or other, with first and last day; no reason is kept).
- Someone off today shows it in orange in Pessoas ("Folga", "Férias até 14/10") and on their
  page. In the task picker, people off on the chosen day are greyed out with the reason and
  listed last in their section, but can still be ticked.
- Separate start dates for the store (Início na loja) and the company (Início no Pingo Doce),
  each with how long ago it was ("4 anos e 7 meses").
- Notes, as a list of short entries.

### Changed
- The person form is split into Pessoa, Equipa, Planeamento, Datas and Notas; the person
  page groups its fields the same way.

## [0.41.0] — 2026-10-07

### Changed
- The people picker for marking tasks done is grouped like Pessoas, with collapsible sections:
  only Livre Serviço · Dia starts open. Headers show how many are ticked inside ("2 ✓"), and a
  search field opens every matching section.

## [0.40.0] — 2026-10-07

### Changed
- The person page has two swipeable tabs: Detalhes (photo, name, role badges, then team,
  horário, nº, phone, birth date and start date) and Histórico (the activity list). It opens on
  Detalhes.

## [0.39.0] — 2026-10-07

### Added
- Collapsible sections in Pessoas: tap a team's header to open or close it. Livre Serviço
  starts open and the other teams collapsed; while searching, every matching section is open.

## [0.38.0] — 2026-10-07

### Added
- Segunda Linha tag for Charcutaria, Meal Solutions, Talho, Peixaria, Padaria and Fruta.
- Personnel count at the top of Pessoas ("42 pessoas · 35 tempo inteiro · 7 tempo parcial";
  "5 de 42 pessoas" while searching).

### Changed
- Roles are combinable tags, shown as badges (Chefe filled; Supervisor, Segunda Linha and
  Permanência outlined) in Pessoas and on the person page. In the form, Função na equipa is
  Membro/Chefe and the tags are tick-chips; Permanência moved there from its switch.
- Frente de Loja and Bem Estar no longer have a chefe.

## [0.37.0] — 2026-10-07

### Added
- Supervisor role in Frente de Loja (any number, between chefe and member): pick it under
  Função na equipa. Pessoas lists supervisors after the chefe, the person page shows it, and
  search matches "supervisor".

## [0.36.0] — 2026-10-07

### Added
- Horário for people: Tempo inteiro (default) or Tempo parcial, set in the person form. Pessoas
  marks part-timers ("Tempo parcial"), the person page shows either, and search matches
  "parcial".

## [0.35.0] — 2026-10-07

### Added
- "Permanência" tag for people who can stand in for management when no chefia is present: a
  switch in the person form, a badge in Pessoas and on the person page, and search matches it.

## [0.34.0] — 2026-10-07

### Added
- Fruta team.

### Changed
- "BemEstar" is now shown as "Bem Estar".

## [0.33.0] — 2026-10-07

### Added
- Livre Serviço is split into a day and a night team: each member picks a turno (Dia/Noite) in
  the form, and Pessoas shows "Livre Serviço · Dia" and "Livre Serviço · Noite", each led by its
  chefe. Members without a turno yet show under "Livre Serviço · Sem turno".

## [0.32.1] — 2026-10-07

### Fixed
- Pessoas: the delete confirmation no longer mentions managers/hierarchy, and the search hint
  says "equipa" instead of "cargo".

## [0.32.0] — 2026-10-07

### Added
- Premade teams for people (Livre Serviço, Gerência, Charcutaria, Meal Solutions, Talho,
  Peixaria, Frente de Loja, BemEstar, Padaria), each with a chefe; Livre Serviço has a chefe de
  dia and a chefe de noite. Pessoas is grouped by team, chefes first.

### Removed
- The cargo (job title) field, manager links ("Reporta a") and the manager-grouped Equipas view.
  Existing people start in "Sem equipa".

## [0.31.1] — 2026-10-07

### Other
- Design spec for premade teams (replacing cargo and managers).

## [0.31.0] — 2026-10-07

### Removed
- The "Ordenar" menu on the Pessoas list (name, nº de colaborador and antiguidade orders,
  letter headers). The list is now always grouped by cargo, people A–Z inside each group.

## [0.30.0] — 2026-10-07

### Added
- Pessoas list: a search bar (name, cargo or nº de colaborador, ignoring accents) and an
  "Ordenar" menu: by name with letter headers, by cargo with a section per cargo, by nº de
  colaborador, or by antiguidade (hire date). The last choice is remembered.

## [0.29.0] — 2026-10-07

### Removed
- The organograma (org chart) view on Pessoas; the page now opens in the list view and the
  app-bar button switches between list and teams.

## [0.28.0] — 2026-10-07

### Removed
- The statistics page (Estatísticas), the missed-day justifications that lived on it, and the
  daily goal for automatic lists that only it used.

## [0.27.2] — 2026-10-07

### Other
- Build with Gradle 9.3.1 and a 3 GB Gradle heap.

## [0.27.1] — 2026-10-07

### Other
- Changelog and versioning rules.

## [0.27.0] — 2026-10-07

### Removed
- The people points system.

## [0.26.0] — 2026-10-07

### Removed
- Product catalogue and barcode scanning; Inventário is now a quick record and Pedidos keep only their header.

## [0.25.0] — 2026-10-07

### Removed
- Shift tracking, task and inventory timers, local notifications, and the Supabase cloud sync, login and in-app updater.

## [0.24.8] — 2026-08-26

### Other
- Remove the single-select person picker.

## [0.24.7] — 2026-08-26

### Changed
- A task shows in every claimant's activity feed.

## [0.24.6] — 2026-08-26

### Changed
- History shows multiple names.

## [0.24.5] — 2026-08-26

### Changed
- Multiple people can claim truck receptions and inventory sessions.

## [0.24.4] — 2026-08-26

### Fixed
- Notification rescheduling in visual/auto list services.

## [0.24.3] — 2026-08-26

### Changed
- Multiple people can claim visual/auto list entries.

## [0.24.2] — 2026-08-26

### Changed
- Multiple people can claim opening/report list finalization.

## [0.24.1] — 2026-08-26

### Changed
- Multiple people can claim custom tasks.

## [0.24.0] — 2026-08-26

### Added
- Multiple people can claim daily/weekly tasks.

## [0.23.5] — 2026-08-26

### Changed
- Name-list fields for multi-claim tasks.

## [0.23.4] — 2026-08-26

### Changed
- Multi-select person picker.

## [0.23.3] — 2026-08-26

### Other
- Implementation plan for multi-claim tasks.

## [0.23.2] — 2026-08-26

### Other
- Design spec for multi-claim tasks.

## [0.23.1] — 2026-08-26

### Fixed
- Backdate feedback and a stale period-key comparison in custom tasks.

## [0.23.0] — 2026-08-26

### Added
- Tarefas Personalizadas (custom tasks) on the home screen.

## [0.22.9] — 2026-08-26

### Fixed
- Custom task completion uses the service day, not the wall clock.

## [0.22.8] — 2026-08-26

### Changed
- CustomTasksScreen.

## [0.22.7] — 2026-08-26

### Changed
- CustomTaskService.

## [0.22.6] — 2026-08-26

### Changed
- CustomTask/CustomTaskEntry models.

## [0.22.5] — 2026-08-26

### Changed
- Shift service and home screen updates.

## [0.22.4] — 2026-08-26

### Other
- Implementation plan for custom tasks.

## [0.22.3] — 2026-08-26

### Other
- Design spec for custom tasks.

## [0.22.2] — 2026-08-25

### Fixed
- Review findings for the multi-manager migration and messaging.

## [0.22.1] — 2026-08-25

### Changed
- Backup service updates.

## [0.22.0] — 2026-08-25

### Added
- Grouped-by-team view on the people screen.

## [0.21.1] — 2026-08-25

### Other
- Extract person row into _PersonTile.

## [0.21.0] — 2026-08-25

### Added
- Selecting multiple managers in the person form.

## [0.20.2] — 2026-08-25

### Changed
- Org chart shows a dual-report person under every manager.

## [0.20.1] — 2026-08-25

### Changed
- Multiple managers per person in PersonService.

## [0.20.0] — 2026-08-25

### Added
- People screen, person form and org chart.

## [0.19.5] — 2026-08-25

### Changed
- Person.managerUuids with a startup migration from managerUuid.

## [0.19.4] — 2026-08-25

### Changed
- People feature backend; main.dart cleanup.

## [0.19.3] — 2026-08-25

### Other
- Ignore the .superpowers/ scratch directory.

## [0.19.2] — 2026-08-25

### Other
- Implementation plan for multi-manager reporting and team grouping.

## [0.19.1] — 2026-08-25

### Other
- Design doc for multi-manager reporting and team grouping.

## [0.19.0] — 2026-06-03

### Added
- Pedidos page: orders built by scanning products, with supplier, expected date and WhatsApp sending.

## [0.18.0] — 2026-05-25

### Changed
- Inventory overhauled into timed sessions with scanned lines; fixed adding products.

## [0.17.0] — 2026-05-23

### Removed
- User badges from the history; improved statistics and justifications for missed days.

## [0.16.0] — 2026-05-15

### Added
- Usernames and employee numbers; various fixes.

## [0.15.2] — 2026-05-14

### Fixed
- Update issues; visual improvements.

## [0.15.1] — 2026-05-14

### Fixed
- Update issues.

## [0.15.0] — 2026-05-14

### Added
- In-app updater.

## [0.14.1] — 2026-05-14

### Changed
- Release build setup (dependencies).

## [0.14.0] — 2026-05-14

### Added
- Cloud saving and user authentication.

## [0.13.0] — 2026-05-13

### Added
- Statistics page (Estatísticas).

## [0.12.1] — 2026-05-13

### Fixed
- History issues.

## [0.12.0] — 2026-05-13

### Added
- Information page (Informações).

## [0.11.0] — 2026-05-13

### Added
- Data import/export.

## [0.10.8] — 2026-05-12

### Fixed
- Various issues.

## [0.10.7] — 2026-05-12

### Fixed
- Various issues.

## [0.10.6] — 2026-05-11

### Changed
- Improved performance.

## [0.10.5] — 2026-05-11

### Fixed
- Various issues.

## [0.10.4] — 2026-05-11

### Fixed
- Various issues.

## [0.10.3] — 2026-05-11

### Changed
- Improved the settings page.

## [0.10.2] — 2026-05-11

### Changed
- More notifications.

## [0.10.1] — 2026-05-11

### Fixed
- Shift tracking.

## [0.10.0] — 2026-05-11

### Added
- Notification system and settings page.

## [0.9.1] — 2026-05-11

### Changed
- Expanded messaging; improved the history page.

## [0.9.0] — 2026-05-11

### Added
- WhatsApp messaging.

## [0.8.0] — 2026-05-11

### Added
- Inventories page (Inventários).

## [0.7.5] — 2026-05-11

### Changed
- Improved the products page.

## [0.7.4] — 2026-05-11

### Fixed
- Text formatting on the tasks page; issue in the visual list.

## [0.7.3] — 2026-05-11

### Changed
- Improved truck reception.

## [0.7.2] — 2026-05-11

### Fixed
- More issues.

## [0.7.1] — 2026-05-10

### Fixed
- Various issues.

## [0.7.0] — 2026-05-10

### Added
- Dedicated history page.

## [0.6.2] — 2026-05-10

### Fixed
- Added a missing daily task.

## [0.6.1] — 2026-05-10

### Changed
- Clock in and daily tasks updates.

## [0.6.0] — 2026-05-10

### Added
- Daily tasks (Tarefas Diárias).

## [0.5.0] — 2026-05-10

### Added
- Replenishment lists (Listas de Reposição).

## [0.4.0] — 2026-05-10

### Added
- Vasilhame as a product department.

## [0.3.0] — 2026-05-10

### Added
- Barcode scanning.

## [0.2.0] — 2026-05-10

### Added
- Truck reception (Receção de Camiões).

## [0.1.1] — 2026-05-10

### Changed
- App translated to Portuguese.

## [0.1.0] — 2026-05-10

### Added
- Initial app: local Isar database and clock in/out.
