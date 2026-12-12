# Planogramas em PDF no Mapa da loja — design

Date: 2026-12-12

## Intent

The store's planogramas arrive as PDFs: a few detail pages first, then one page per gôndola in
order (sometimes two pages for one gôndola). Today a planograma in the app is only a typed name
on a `MapaItem` with a done flag. We want the real PDF in the app, tied to the gôndolas it
covers, so that:

- **At the shelf** someone (e.g. looking for a missing product) taps a gôndola on the Mapa da
  loja and sees just that gôndola's page(s), not the whole PDF.
- **Checking progress** someone goes through the planogramas and marks them feito / por fazer.

## Goals

- Upload a planograma PDF to the store and assign it to an ordered run of gôndolas.
- The order of the run is the direction: the first gôndola tapped gets the first gôndola page.
- Tapping a gôndola opens only its page(s).
- Done as a whole by default, with a "partially done" option per gôndola.
- Replace a planograma's PDF with a new version; re-edit its gôndolas at any time.
- Works offline once a PDF has been opened on the device, like photos.

## Non-goals

- Áreas and corredores (dropped for now; may come later).
- Reading the PDF's content (product names, codes). Pages are shown as images of the page only.
- Searching products.
- Migrating the hand-typed `Planograma` entries on `MapaItem`: they stay as they are.

## Anti-goals

- A gôndola showing the wrong page silently. A run whose page count doesn't match its
  gôndolas must say so ("Precisa de revisão").
- Two phones disagreeing about a planograma's done state for half its gôndolas.

## Approaches

1. **(Chosen)** A planograma is its own synced record; its PDF is stored like photos. One row
   holds the name, PDF reference, start page, ordered gôndolas with page counts and done state.
   Marking done is one write. The photo store needs to accept a PDF.
2. Copy page numbers onto each `MapaItem`. Simple to show, but one planograma spread over many
   rows: done-as-a-whole means writing every row, and editing the run rewrites them all.
3. Online only, like Documentos. Documentos is the same for every store and admin-only; this
   would need new server rules and wouldn't work offline on the shop floor.

## Decided

### Data: `MapaPlanograma` (new synced collection)

Registered in `LocalDb.collections`, `SyncFields`, `toJson` / `fromJson`, keyed online by its
`syncUuid` (no `syncKey`).

- `name` — e.g. "Bolachas 2027".
- `pdfRef` — `photo:<uuid>.pdf` through `PhotoStore` (see Storage).
- `pageCount` — pages in the PDF, read on upload.
- `startPage` — 1-based page of the first gôndola, typed by the user ("Começa na página").
- `gondolas` — ordered list of `{item: MapaItem.syncUuid, pages: 1|2...}`. Page ranges are
  derived: the first gôndola gets `startPage .. startPage+pages-1`, the next continues.
- Done state: `done`, `doneByNames`, `doneAt` for the whole planograma; `partial` (bool) and,
  per gôndola entry, `done` / `doneByNames` / `doneAt` when partial.
- `history` — embedded list of earlier versions: `{pdfRef, replacedAt, replacedBy, done,
  doneByNames, doneAt}`, so a replaced version's "feito" is kept.
- `createdAt`, `createdBy`.

Derived (pure helpers in `lib/models/mapa_planograma.dart`, tested):

- `pagesFor(planograma, itemUuid)` → the page numbers of that gôndola, or empty.
- `assignedPages(p)` = sum of pages; `availablePages(p)` = `pageCount - startPage + 1`.
- `needsReview(p)` when `assignedPages != availablePages`, or any gôndola uuid no longer
  exists (item deleted).
- `planogramasOf(itemUuid, all)` → those that include the item.
- Partial progress text: "3 de 5 gôndolas".

### Storage

- PDF bytes go through `PhotoStore` (local `local_photos` table + the store folder of the
  `photos` bucket). Add `PhotoStore.addPdf(bytes)` naming it `<uuid>.pdf`, and make the
  Supabase upload's `contentType` `application/pdf` for `.pdf` names. The bucket has no MIME
  restriction, so no migration is needed.
- Never deleted online (same rule as photos). A replaced PDF stays online; it may be removed
  from the device.

### Who

- Upload, assign, edit gôndolas, replace PDF, delete: level 3+ (`StoreAccess.canEditMapa`,
  app-side, like the rest of "Editar planta").
- View and mark feito / por fazer / parcial: every member.

### Flows

**New planograma** (level 3+, from the Mapa's planogramas list):

1. Pick a PDF. Type the name. The app reads the page count.
2. "Começa na página" (the first gôndola page, typed).
3. Assignment mode on the map: tap gôndolas in order; each shows its order number and pages.
   Tapping a selected gôndola again removes it; the pages after it shift back. Each selected
   gôndola has a pages stepper (default 1). A bar shows "8 de 8 páginas atribuídas"
   (mismatch shown in warning colour, but saving is allowed; it then shows "Precisa de
   revisão").
4. Save.

Which items count as gôndolas for assignment: kinds with `details` (gôndola, meia gôndola,
topo, ilha, arca, mural, topo refrigerado...) — any item that can hold a planograma.

**Viewing** (everyone): tapping an item (Ver tool, or the list view / `MapaItemScreen`) shows
the planogramas that include it. One → opens its page(s) for this item directly. Several →
list to pick. The viewer shows only those pages (pdfrx, rendering selected pages), with the
planograma name, "Gôndola 3 de 8" and a way to open the whole PDF (detail pages included).

**Marking done** (everyone): on the planograma: "Feito" (whole; asks who, like today's
planograma marking), "Por fazer" (clears). "Parcialmente feito" switches to per-gôndola ticks
in the planograma's gôndola list. The map's item colour (`itemState`) takes these planogramas
into account alongside the hand-typed ones: an item with a por fazer PDF planograma (or its
gôndola not done in a partial one) is orange.

**Replace PDF** (level 3+): "Substituir PDF" → pick file → confirm "Começa na página". The
gôndolas and order stay. The current version goes to `history` and the planograma returns to
por fazer. If the page count no longer matches, the app warns and opens assignment mode.

**Layout change** (a gôndola moves from B to A): editing A's gôndolas (any time, not only
after replacing), tapping a gôndola already in B asks: "Esta gôndola está no planograma B" →
"Passar para A" (removes it from B; B then needs review) or "Ficar nos dois".

**Deleted map item**: its entries stay in the planograma's list as "Gôndola removida" and the
planograma needs review until edited.

### List

A "Planogramas" list reached from the Mapa da loja (app bar), every member: name, gôndola
count, state (Feito / Por fazer / 3 de 5 / Precisa de revisão), newest first, with filters for
por fazer / precisa de revisão.

## Calls made in writing this up (check these)

- A partial planograma whose gôndolas all get ticked becomes Feito as a whole.
- The hand-typed planogramas and their "Novo planograma" button stay on `MapaItemScreen`,
  listed under the PDF ones.
- No upload size limit beyond Supabase Storage's default; a PDF is read once for its page count.
- A partial planograma's per-gôndola done marks are cleared when the PDF is replaced.

## Left to the builder

- Exact screen layout (list placement in the app bar vs a tab; phone and wide layouts, per
  CLAUDE.md "Lay out new screens for both widths").
- How assignment mode is painted (order numbers on items in `_PlanPainter`).
- Single-page rendering approach in pdfrx.
- Demo rows: needs a generated PDF (`simplePdf`-style) with a few pages.
- Tutorial: raise the Mapa section's `version` and add a step; release note entry.
- Merge rule: last write wins on the row (normal sync); acceptable since edits are rare.
- Privacy policy: no personal data beyond who marked done (already kept for planogramas).
