# Planogramas em PDF Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task (this project never uses subagents). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Upload planograma PDFs to the store, assign their gôndola pages to an ordered run of
Mapa da loja items, show a tapped gôndola's page(s) only, and mark planogramas feito as a whole
or per gôndola.

**Architecture:** A new synced collection `MapaPlanograma` (one JSON row per planograma, like
`MapaItem`), with all assignment and done logic as pure functions in
`lib/models/mapa_planograma.dart`. The PDF bytes go through `PhotoStore` as `photo:<uuid>.pdf`.
`MapaPlanogramaService` saves rows; the Mapa screen gains an assignment mode; new screens list
planogramas, show one, and render a gôndola's pages with pdfrx.

**Tech Stack:** Flutter, local Drift store (`LocalDb` JSON rows), `PhotoStore`, `pdfrx` 3,
`file_picker` 13.

**Spec:** `docs/superpowers/specs/2026-12-12-planogramas-pdf-design.md`

## Global Constraints

- UI text in Portuguese (pt_PT). Strings fixed by the spec: "Começa na página", "Substituir PDF",
  "Feito", "Por fazer", "Parcialmente feito", "Precisa de revisão", "Gôndola removida",
  "Passar para {A}", "Ficar nos dois", "Esta gôndola está no planograma {B}",
  "{n} de {m} páginas atribuídas", "{n} de {m} gôndolas", "Gôndola {i} de {n}",
  "Ver PDF completo".
- Saves through `SyncMeta.stamp`, deletes through `SyncMeta.softDelete` (never hard delete).
- Never rename a JSON field once shipped.
- Upload / assign / edit gôndolas / replace / delete: `StoreAccess.canEditMapa` (level 3+,
  app-side). View and mark done: everyone.
- Colours through the `BuildContext` helpers in `lib/theme.dart`; app-bar tabs via `appBarTabs`;
  `SafeArea` around bodies; lay out screens for phone and wide (`ReadableWidth`).
- No `dart:io` / `path_provider` outside conditional imports.
- Widget tests: `openAppDb`/`closeAppDb`, `pumpApp`, `settle`, `tapAndSettle`, `dbCall`; never
  `pumpAndSettle`. pdfrx doesn't run under `flutter test`: page count and page rendering go
  through overridable hooks (Tasks 4, 6).
- Every commit is a version: bump `pubspec.yaml` and `appVersion` in `lib/app_version.dart`
  together, BUILD +1, a `CHANGELOG.md` entry, annotated tag `vX.Y.Z`. Tasks 1–6 are PATCH
  (0.121.1 … 0.121.6, builds 286 … 291); Task 7 is MINOR 0.122.0+292 with the release note.
- Verify each task with `flutter analyze` and `flutter test -j 2`. No APK builds.

## Review Focus

1. A PDF whose start page is past its last page (`startPage > pageCount`): `availablePages` is
   0, never negative; the planograma needs review — test in Task 1.
2. A gôndola deleted from the map while assigned: its entry shows "Gôndola removida", it gets
   no pages shown on the map, the planograma needs review — test in Task 1 (`needsReview`) and
   Task 5 (list text).
3. A gôndola with 2 pages in the middle of the run: every later gôndola's pages shift by one —
   test in Task 1.
4. Replacing the PDF of a partial planograma: per-gôndola marks clear and the old done state
   is kept in `history` — test in Task 1.
5. The same gôndola in two planogramas: tapping it in Ver lists both; one done and one not
   keeps the item orange — tests in Task 3 and Task 6.

---

### Task 1: `MapaPlanograma` model and pure helpers

**Files:**
- Create: `lib/models/mapa_planograma.dart`
- Modify: `lib/services/local_db.dart` (add `mapaPlanogramas` collection next to `mapaItems`,
  register it in `collections`)
- Create: `test/mapa_planograma_test.dart`
- Add: `docs/superpowers/specs/2026-12-12-planogramas-pdf-design.md`, this plan

**Interfaces:**
- Produces:
  - `class PlanogramaGondola { String item; int pages = 1; bool done; List<String> doneByNames; DateTime? doneAt; toJson/fromJson }`
  - `class PlanogramaVersao { String pdfRef; DateTime replacedAt; String replacedBy; bool done; List<String> doneByNames; DateTime? doneAt; toJson/fromJson }`
  - `class MapaPlanograma with SyncFields { String name; String pdfRef; int pageCount; int startPage = 1; List<PlanogramaGondola> gondolas; bool done; List<String> doneByNames; DateTime? doneAt; bool partial; List<PlanogramaVersao> history; DateTime createdAt; String createdBy; toJson/fromJson }`
    JSON keys = field names; dates via `dateToJson`/`dateFromJson` like `mapa.dart`.
  - `LocalDb.instance.mapaPlanogramas` (`LocalCollection<MapaPlanograma>`, name `'MapaPlanograma'`)
  - `enum PlanogramaState { porFazer, parcial, feito }`
  - `List<int> pagesFor(MapaPlanograma p, String itemUuid)`
  - `int assignedPages(MapaPlanograma p)`; `int availablePages(MapaPlanograma p)` (= `max(0, pageCount - startPage + 1)`)
  - `bool needsReview(MapaPlanograma p, Set<String> itemUuids)`
  - `List<MapaPlanograma> planogramasOf(String itemUuid, Iterable<MapaPlanograma> all)`
  - `bool gondolaDone(MapaPlanograma p, String itemUuid)`
  - `PlanogramaState planogramaState(MapaPlanograma p)`
  - `String gondolasProgressText(MapaPlanograma p)` → `'3 de 5 gôndolas'`
  - `String pagesAssignedText(MapaPlanograma p)` → `'8 de 8 páginas atribuídas'`
  - Mutators (change `p` in place; the service saves): `toggleGondola(p, uuid)` (append, or
    remove if present), `setGondolaPages(p, uuid, int pages)` (min 1),
    `markWhole(p, List<String> names, DateTime at)`, `clearDone(p)`,
    `markGondola(p, uuid, bool done, List<String> names, DateTime at)` (sets `partial`; when all
    gôndolas are done becomes whole done with `partial = false`),
    `replacePdf(p, {required String pdfRef, required int pageCount, required int startPage, required String by, required DateTime at})`
    (pushes the current version to `history`, clears whole and per-gôndola done, `partial = false`).

- [ ] **Step 1: Write the failing tests** in `test/mapa_planograma_test.dart`:
  - `pagesFor` with `startPage: 4`, gôndolas `[a(1), b(2), c(1)]` → `a: [4]`, `b: [5, 6]`, `c: [7]`, unknown → `[]`.
  - `availablePages` for `pageCount: 10, startPage: 4` → 7; `pageCount: 3, startPage: 5` → 0.
  - `needsReview`: assigned 4 of 4 with all uuids present → false; one uuid missing from the set → true; assigned 4 of 7 → true; `startPage` past the end → true.
  - `toggleGondola` twice on the same uuid leaves it out; order of the rest unchanged.
  - `markGondola` on 2 of 3 → `planogramaState == parcial`, `gondolasProgressText == '2 de 3 gôndolas'`; the 3rd → `feito`, `partial == false`.
  - `gondolaDone`: whole done → true for every gôndola; partial → only ticked ones.
  - `replacePdf` on a partial planograma → `history.length == 1` with the old `pdfRef` and done names, every gôndola `done == false`, state `porFazer`, gôndolas and order kept.
  - `planogramasOf` returns both planogramas that list the uuid.
  - JSON round trip of a full `MapaPlanograma` (all fields, history, gôndolas) equals the original's `toJson()`.
  - `fromJson({})` gives `startPage == 1`, empty lists (older/missing fields).
- [ ] **Step 2:** `flutter test test/mapa_planograma_test.dart` — FAIL (file missing).
- [ ] **Step 3:** Implement the model and helpers; register the collection in `LocalDb`.
- [ ] **Step 4:** `flutter test test/mapa_planograma_test.dart test/local_db_test.dart` — PASS.
- [ ] **Step 5:** Bump to 0.121.1+286, CHANGELOG ("Planogramas em PDF: o modelo"), commit `feat: Mapa da loja planograma PDF model` with spec and plan, tag `v0.121.1`.

### Task 2: PDF storage and `MapaPlanogramaService`

**Files:**
- Modify: `lib/services/photo_store.dart` (`addPdf`), `lib/services/supabase_sync_remote.dart:106` (content type)
- Create: `lib/services/mapa_planograma_service.dart`
- Create: `test/mapa_planograma_service_test.dart`

**Interfaces:**
- Consumes: Task 1's model and mutators.
- Produces:
  - `Future<String> PhotoStore.addPdf(Uint8List bytes)` → `'photo:<uuid>.pdf'`
  - upload `contentType`: `.pdf` → `'application/pdf'`, `.png` → `'image/png'`, else `'image/jpeg'`
  - `class MapaPlanogramaService extends ChangeNotifier` singleton `instance`, listens remote to `{'MapaPlanograma'}`:
    - `Future<List<MapaPlanograma>> all()` (newest `createdAt` first)
    - `Future<MapaPlanograma> create({required String name, required Uint8List pdf, required int pageCount, required int startPage, required String by})`
    - `Future<void> save(MapaPlanograma p)`
    - `Future<void> saveAssignment(MapaPlanograma p, {List<MapaPlanograma> takeFrom = const []})` — removes each of `p`'s gôndolas from every `takeFrom` planograma and saves all in one `LocalDb.transaction`
    - `Future<void> replace(MapaPlanograma p, {required Uint8List pdf, required int pageCount, required int startPage, required String by})`
    - `Future<void> delete(MapaPlanograma p)` (soft delete)
    - `Future<Uint8List?> pdfBytes(MapaPlanograma p)` (through `PhotoStore.load`)

- [ ] **Step 1: Failing tests** (`openAppDb`, `dbCall`): `create` stores a row whose `pdfRef` ends in `.pdf` and `PhotoStore.load` returns the same bytes; `saveAssignment(a, takeFrom: [b])` with a shared uuid leaves it only in `a` and both rows saved; `replace` keeps gôndolas, adds history, new `pdfRef`; `delete` hides it from `all()`.
- [ ] **Step 2:** run — FAIL.
- [ ] **Step 3:** implement.
- [ ] **Step 4:** `flutter test test/mapa_planograma_service_test.dart` — PASS.
- [ ] **Step 5:** 0.121.2+287, CHANGELOG, commit `feat: Mapa da loja planograma PDFs stored with the photos`, tag.

### Task 3: Item colour and totals include PDF planogramas

**Files:**
- Modify: `lib/models/mapa.dart:645-669` (`itemState`, `mapaSummary`)
- Modify: `lib/screens/mapa/plan_painter.dart:36`, `lib/screens/mapa/tools.dart:455-460`, `lib/screens/mapa_screen.dart` (load `MapaPlanogramaService.all()`, listen to it, pass on)
- Test: `test/mapa_test.dart`

**Interfaces:**
- Produces: `ItemState itemState(MapaItem i, {Iterable<MapaPlanograma> pdf = const []})` where `pdf` is `planogramasOf(i.syncUuid, …)`: empty when no typed and no PDF planograma; `porFazer` when any typed por fazer or any PDF with `!gondolaDone(p, i.syncUuid)`; else `feito`.
  `mapaSummary(items, {Iterable<MapaPlanograma> pdf = const []})` adds each PDF planograma once: por fazer unless `planogramaState == feito`.
  `_PlanPainter` takes `Map<String, List<MapaPlanograma>> pdfByItem`.

- [ ] **Step 1: Failing tests:** an item with no typed planogramas and a por fazer PDF one → `porFazer`; in two PDF planogramas, one feito one not → `porFazer`; both feito → `feito`; partial with this gôndola ticked → `feito`; summary counts a PDF planograma over 3 items once.
- [ ] **Step 2–4:** fail, implement, `flutter test test/mapa_test.dart test/mapa_screen_test.dart` PASS.
- [ ] **Step 5:** 0.121.3+288, commit `feat: Mapa da loja colours items by their PDF planogramas`, tag.

### Task 4: Planogramas list and planograma screen

**Files:**
- Create: `lib/screens/planogramas_screen.dart` (list), `lib/screens/planograma_screen.dart` (one planograma)
- Modify: `lib/screens/mapa_screen.dart` app bar (an action "Planogramas", icon `Icons.description_outlined`, opens the list)
- Test: `test/planogramas_screen_test.dart`

**Interfaces:**
- Consumes: Tasks 1–2.
- Produces:
  - `PlanogramasScreen()`; `static Future<int> Function(Uint8List) debugPageCount` defaulting to pdfrx (`PdfDocument.openData`, `pages.length`, then `dispose`); tests set it.
  - `PlanogramaScreen({required String uuid})`.
- List: each row shows name, `gondolasProgressText` or Feito / Por fazer, and "Precisa de revisão" in `warningText` when `needsReview`; filter chips Todos / Por fazer / Precisa de revisão. "+" (canEditMapa): pick PDF (`FilePicker.pickFile`, `allowedExtensions: ['pdf']`, `isPdf` check, 50 MB max as in `documents_screen.dart`), dialog with Nome (prefilled from the file name) and "Começa na página" (number, 1..pageCount, default 1), `create`, then push `MapaScreen(assigning: uuid)` (Task 5).
- Planograma screen: header (name, state, `pagesAssignedText`), gôndolas list in order ("Gôndola 3 de 8" + item name or kind label, its pages "pág. 5–6", "Gôndola removida" when the item is gone); actions "Feito" (person picker "Quem fez o planograma?", as `mapa_item_screen.dart:113`), "Por fazer", "Parcialmente feito" (shows per-gôndola checkboxes, each asks who on ticking); level 3+: "Editar gôndolas" (Task 5), "Substituir PDF" (pick, "Começa na página", warn "O novo PDF tem {n} páginas de gôndolas; estão atribuídas {m}." and offer to open the assignment when they differ), "Ver PDF completo" (Task 6), "Apagar" (confirm).

- [ ] **Step 1: Failing widget test:** with `debugPageCount = (_) async => 6` and a row created through the service with 2 items assigned: the list shows its name and "Por fazer"; open it, tap "Feito", pick a person → the row is `feito` (via `dbCall`); "Parcialmente feito", tick one gôndola → "1 de 2 gôndolas".
- [ ] **Step 2–4:** fail, implement, `flutter test test/planogramas_screen_test.dart` PASS.
- [ ] **Step 5:** 0.121.4+289, commit `feat: Mapa da loja planogramas list and page`, tag.

### Task 5: Assignment mode on the Mapa

**Files:**
- Modify: `lib/screens/mapa_screen.dart` (constructor `MapaScreen({super.key, this.assigning})`, `final String? assigning` = planograma uuid), `lib/screens/mapa/tools.dart` (`_AssignBar`), `lib/screens/mapa/plan_painter.dart` (order number badge on assigned items)
- Test: `test/mapa_assign_test.dart`

**Behaviour:**
- In assignment mode the edit toolbar is replaced by `_AssignBar`: `pagesAssignedText` (warning colour on mismatch), the ordered selected gôndolas as chips with a 1–2+ pages stepper each, Cancelar and Guardar. Taps on items with `kind.details` call `toggleGondola` on a working copy; other taps do nothing; pan/zoom unchanged.
- Tapping an item already in another planograma `B` (not yet chosen this visit) shows a dialog "Esta gôndola está no planograma B" with "Passar para A" (adds B to `takeFrom`) / "Ficar nos dois" / Cancelar.
- Guardar → `saveAssignment(p, takeFrom: …)` then pop. Saving with a mismatch is allowed.
- Each assigned item is drawn with its order number (1, 2, …) in a filled badge.

- [ ] **Step 1: Failing widget test:** two gôndolas on the map, planograma with `pageCount: 3, startPage: 2`; open `MapaScreen(assigning:)`, tap both with `MapaScreen.debugCellToGlobal` → "2 de 2 páginas atribuídas"; tap the first again → "1 de 2 páginas atribuídas"; tap it again and Guardar → the row's gôndolas are `[second, first]`. Second test: item in planograma B, tap it, "Passar para A", Guardar → B no longer lists it.
- [ ] **Step 2–4:** fail, implement, `flutter test test/mapa_assign_test.dart test/mapa_screen_test.dart` PASS.
- [ ] **Step 5:** 0.121.5+290, commit `feat: Mapa da loja assigns a planograma's pages by tapping gôndolas`, tag.

### Task 6: A gôndola's pages

**Files:**
- Create: `lib/screens/planograma_pages_screen.dart`
- Modify: `lib/screens/mapa_item_screen.dart` (a "Planogramas (PDF)" section above the typed ones: each `planogramasOf` row with its state for this gôndola and its pages; tap → pages screen; when exactly one, a prominent "Ver planograma" button), `lib/screens/mapa_screen.dart:916` unchanged (Ver still opens `MapaItemScreen`)
- Test: `test/planograma_pages_screen_test.dart`

**Interfaces:**
- Produces: `PlanogramaPagesScreen({required String uuid, String? itemUuid})` — with `itemUuid` shows only `pagesFor(p, itemUuid)`, titled with the name and "Gôndola {i} de {n}"; without it, every page (the "Ver PDF completo" of Task 4). Bytes via `MapaPlanogramaService.pdfBytes`; null → "PDF por descarregar. Liga-te à internet e tenta de novo." with a retry.
  `static Widget Function(Uint8List pdf, int page) debugPage` defaulting to pdfrx (`PdfDocumentViewBuilder.data` + `PdfPageView(pageNumber:)`, or `PdfViewer.data` limited to the pages); tests set it to a `Text('página $page')`.

- [ ] **Step 1: Failing widget test:** a planograma `startPage: 4`, gôndolas `[a(1), b(2)]`; `PlanogramaPagesScreen(uuid:, itemUuid: b)` shows "página 5" and "página 6", not "página 4", and "Gôndola 2 de 2". `MapaItemScreen(uuid: a)` for an item in two planogramas lists both names.
- [ ] **Step 2–4:** fail, implement, PASS.
- [ ] **Step 5:** 0.121.6+291, commit `feat: Mapa da loja shows a gôndola's planograma pages`, tag.

### Task 7: Demo, tutorial, release, docs

**Files:**
- Modify: `lib/services/simple_pdf.dart` (add `Uint8List simplePdfPages(List<({String title, List<String> lines})> pages)`; `simplePdf` calls it with one page), `lib/services/demo_data.dart` (one planograma over the demo's gôndolas: 2 detail pages, then one page per gôndola titled "Gôndola N", one gôndola with 2 pages, partial with one done), `lib/screens/tutorial_screen.dart` (Mapa section `version: 9`, a step "Planogramas em PDF": upload, começa na página, tap the gôndolas in order, tap a gôndola to see its page, Feito / Parcialmente feito), `lib/models/release_notes.dart` (0.122.0 entry in plain Portuguese), `CHANGELOG.md`, `CLAUDE.md` (Mapa da loja paragraph: `MapaPlanograma`, PDF through `PhotoStore` as `.pdf`, the service, assignment mode, test files list), `lib/screens/presentation_screen.dart` only if it lists Mapa features.
- Test: `test/demo_data_test.dart` (the demo planograma exists, `needsReview` false, `simplePdfPages` output starts with `%PDF` and has `/Count N`).

- [ ] **Step 1:** failing demo test; **Step 2:** implement; **Step 3:** `flutter analyze` clean and `flutter test -j 2` all PASS.
- [ ] **Step 4:** 0.122.0+292 (MINOR: new feature), commit `feat: Mapa da loja planogramas em PDF`, tag `v0.122.0`.
