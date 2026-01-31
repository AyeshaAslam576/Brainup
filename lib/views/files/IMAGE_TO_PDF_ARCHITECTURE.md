# Image to PDF – Architecture Improvement Guide

This document describes the **current architecture**, **recommended improvements**, and **step-by-step migration** so the Image to PDF submodule is easier to test, maintain, and align with the rest of the app (e.g. PDF reader ViewModel, Provider usage).

---

## 1. Current State

| Layer | Location | Responsibility |
|-------|----------|----------------|
| **Screen** | `lib/views/files/image_to_pdf_screen.dart` | UI + all state (`_imagePaths`, `_isGenerating`, `_error`, `_creationCurrent`, `_creationTotal`, `_staggerNewIndices`) + all logic (pick, remove, reorder, takePhoto, createPdf, dialogs, snackbars) |
| **Service** | `lib/services/image_to_pdf_service.dart` | PDF creation only: `createPdfFromImages()` → `ImageToPdfResult` |

**Issues:**

- **Fat screen**: ~1200+ lines; state and business logic live in the widget. Hard to unit-test without a widget test.
- **No dependency injection**: `ImageToPdfService` is created inside the State with `final ImageToPdfService _service = ImageToPdfService()`. Cannot swap or mock in tests.
- **Main-isolate PDF work**: `createPdfFromImages` runs on the main isolate. For 30+ images, UI can jank.
- **No ViewModel**: Unlike `PdfReaderViewModel` / timetable ViewModels, there is no `ChangeNotifier`; the screen is the single source of truth and is not reusable.

---

## 2. Recommended Architecture (Target)

```
┌─────────────────────────────────────────────────────────────────┐
│  ImageToPDFScreen (presentation)                                 │
│  - Builds UI from ViewModel (Consumer / watch)                    │
│  - Calls ViewModel methods (pickImages, removeImage, createPdf)  │
│  - Shows dialogs/snackbars (can be triggered by ViewModel or    │
│    by callbacks from ViewModel)                                  │
└───────────────────────────────┬─────────────────────────────────┘
                                │ depends on
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│  ImageToPdfViewModel (ChangeNotifier)                            │
│  - imagePaths, isGenerating, error, creationCurrent/Total,       │
│    staggerNewIndices                                             │
│  - pickImages(), removeImage(), clearAll(), reorder(),           │
│    takePhoto(), createPdf(options)                                │
│  - Uses ImageToPdfService (injected)                             │
│  - Optionally: run createPdf in isolate (compute / Isolate.run)  │
└───────────────────────────────┬─────────────────────────────────┘
                                │ depends on
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│  ImageToPdfService (injected via Provider)                        │
│  - createPdfFromImages(paths, options) → ImageToPdfResult        │
│  - Pure business logic; no Flutter/widget dependency             │
└─────────────────────────────────────────────────────────────────┘
```

**Provider setup:**

- **App level** (e.g. `main.dart`): `Provider<ImageToPdfService>(create: (_) => ImageToPdfService())`.
- **Route level** (when pushing Image→PDF):  
  `ChangeNotifierProvider<ImageToPdfViewModel>(create: (ctx) => ImageToPdfViewModel(ctx.read<ImageToPdfService>())`  
  so each time the user opens “Image → PDF” they get a **fresh** ViewModel (empty list).

---

## 3. Improvement 1: ViewModel (ChangeNotifier)

**Goal:** Move list state and all “actions” (pick, remove, reorder, take photo, create PDF) into an `ImageToPdfViewModel`. The screen only binds UI and calls the ViewModel.

**ViewModel state (mirror current screen state):**

- `List<String> imagePaths`
- `bool isGenerating`
- `String? error`
- `int creationCurrent`, `int creationTotal` (for progress)
- `Set<int> staggerNewIndices` (for staggered animation; could be cleared after a short delay inside ViewModel)

**ViewModel methods:**

- `Future<void> pickImages()` – use a **file picker interface** (injectable) so you can mock it in tests; or keep `FilePicker` in ViewModel and accept the dependency.
- `void removeImage(int index)` – remove at index; no snackbar here (snackbar is UI; ViewModel can expose “lastRemovedPath” and “lastRemovedIndex” for the screen to show Undo, or the screen can pass an `onRemoved` callback).
- `void clearAll()`
- `void reorder(int oldIndex, int newIndex)`
- `Future<void> takePhoto()` – same idea: inject image picker or keep in ViewModel.
- `Future<ImageToPdfResult?> createPdf({String? fileName, ImageToPdfPageSize pageSize})` – calls service, updates `isGenerating` / progress / error; returns `ImageToPdfResult?` on success so the **screen** can show success sheet and “X pages, Y skipped”.

**Benefits:**

- Screen becomes a thin UI layer: `Consumer<ImageToPdfViewModel>` (or `watch`) + buttons that call `viewModel.pickImages()`, etc.
- ViewModel is **unit-testable** without Flutter: you can mock `ImageToPdfService` and (if abstracted) file picker / image picker, then test reorder, remove, duplicate filtering, and createPdf flow.
- Logic can be reused (e.g. from a different entry point or a smaller “create PDF” widget).

**Suggested file:**  
`lib/viewmodels/image_to_pdf_viewmodel.dart` (or `lib/features/image_to_pdf/` if you introduce a feature folder).

---

## 4. Improvement 2: Inject Service via Provider

**Goal:** Do not create `ImageToPdfService()` inside the screen or ViewModel constructor without injection. Provide it from the widget tree so tests (and future variants) can provide a mock.

**Steps:**

1. In `main.dart` (or wherever you register `RecentPdfRepository`, etc.), add:
   ```dart
   Provider<ImageToPdfService>(
     create: (_) => ImageToPdfService(),
   ),
   ```
2. When creating `ImageToPdfViewModel`, pass the service:
   ```dart
   ImageToPdfViewModel(context.read<ImageToPdfService>())
   ```
3. In unit tests, use a fake or mock `ImageToPdfService` (e.g. returns a predefined path and result) and pass it into the ViewModel.

**Benefits:**

- Same service instance can be reused if you ever need it elsewhere.
- Easy to swap implementation (e.g. one that uploads to cloud).
- Testability: no real file I/O in tests.

---

## 5. Improvement 3: Heavy Work Off UI (Isolate)

**Goal:** Run `createPdfFromImages` (or the heavy part of it) in a separate isolate so the UI thread stays responsive for large image counts.

**Options:**

- **A. `compute` (Flutter)**  
  - Constraint: the function passed to `compute` must be a **top-level or static** function and its arguments must be sendable (no closures, no `this`).  
  - So you’d split the API: e.g. `ImageToPdfService.createPdfFromImagesInIsolate(paths, options)` that internally uses `compute(_createPdfEntry, payload)` where `_createPdfEntry` is a static function that builds the PDF and returns bytes or a result. The main isolate then writes the file and reports progress if needed (progress callbacks cannot cross isolate boundaries easily; you’d typically do progress in the main isolate by having the isolate do work in chunks and return after each chunk, or accept no progress during isolate run).

- **B. `Isolate.run` (Dart 2.19+)**  
  - Same idea: run a static/top-level function in a new isolate.  
  - `await Isolate.run(() => _buildPdfStatic(paths, pageSize));` and return a result (e.g. PDF bytes); main isolate writes file and updates UI.

**Practical approach:**

- Keep the **current** `createPdfFromImages` on the main isolate for small lists (e.g. &lt; 20 images) so progress callback keeps working.
- For larger lists (e.g. ≥ 20), call a **static** method via `compute`/`Isolate.run` that builds the PDF and returns bytes (or a simple result object). Main isolate: write file, then show success. Progress during isolate run can be approximated (e.g. “Creating PDF…”) without per-page updates, or you could chunk (e.g. process 10 images at a time on the isolate and return progress between chunks).

**Benefits:**

- No UI jank when creating PDFs from many images.
- Better perceived performance.

---

## 6. Improvement 4: Thumbnails / List Performance

**Goal:** Keep the list scroll smooth when there are many images.

**Current:** Each list tile uses `Image.file(path)` at 56×56. For 50+ images, that’s 50+ file reads and decodes on the main thread.

**Improvements:**

- **Resize/thumbnail:** Before adding to the list, or in a separate cache, generate a small thumbnail (e.g. 100×100) and use it in the tile. You can use the `image` package to decode and resize in an isolate and cache the result (e.g. in memory or a temp directory).
- **Lazy loading:** Ensure list items are built only when visible (you already use `ListView.builder`; keep it).
- **Placeholder:** Show a placeholder or a low-res preview while the thumbnail loads.

**Priority:** Medium; implement after ViewModel + injection if you see scroll jank with many images.

---

## 7. Optional: Feature Folder Structure

If you want the Image to PDF flow to be a self-contained “feature” (like `lib/features/files/pdf/`), you could move to:

```
lib/features/image_to_pdf/
  data/           (if you add models / repositories later)
  presentation/
    image_to_pdf_screen.dart
    widgets/      (e.g. _ImageTile, _SuccessBottomSheet as separate files)
  viewmodel/
    image_to_pdf_viewmodel.dart
  (service stays in lib/services/ or move to features/.../data or services)
```

This is optional; the main gain is from ViewModel + injection + optional isolate, not from moving files.

---

## 8. Testing Strategy

**With ViewModel + injected service:**

- **Unit tests for `ImageToPdfViewModel`:**
  - Mock `ImageToPdfService` (e.g. returns a fixed `ImageToPdfResult`).
  - Test: `pickImages` (if you inject a fake picker that returns paths), `removeImage`, `reorder`, `clearAll`, duplicate filtering (e.g. “already added” when adding same path twice), `createPdf` success and error (service throws).
- **Unit tests for `ImageToPdfService`:**
  - Use real temp files (or in-memory bytes) and assert output PDF exists and page count; test “missing file” skips and result counts.

**Without ViewModel (current):**

- You need widget tests or integration tests to drive the screen and assert on behavior; heavier and slower.

---

## 9. Migration Steps (Incremental)

**Phase 1 – Inject service (minimal change)**  
1. Add `Provider<ImageToPdfService>(create: (_) => ImageToPdfService())` in `main.dart`.  
2. In `ImageToPDFScreen`, get service from context: `context.read<ImageToPdfService>()` (e.g. in `initState` or first build) and store in a field.  
3. Remove `final ImageToPdfService _service = ImageToPdfService();`.  
4. Run the app; behavior unchanged.

**Phase 2 – Introduce ViewModel** *(done)*  
1. Create `ImageToPdfViewModel(ImageToPdfService service)` with state: `imagePaths`, `isGenerating`, `error`, `creationCurrent`, `creationTotal`, `staggerNewIndices`.  
2. Move `pickImages`, `removeImage`, `clearAll`, `reorder`, `takePhoto`, `createPdf` logic from screen into ViewModel (ViewModel calls service; for picker/camera, ViewModel can still call `FilePicker`/`ImagePicker` or you can inject abstractions).  
3. `ImageToPDFScreen` provides its own `ChangeNotifierProvider<ImageToPdfViewModel>` and child `_ImageToPDFView`; no change needed at push site.  
4. In the screen, replace `setState` with `viewModel.pickImages()` etc., and use `context.watch<ImageToPdfViewModel>()` to rebuild when ViewModel notifies.  
5. Keep dialogs/snackbars in the screen; get result from ViewModel (`createPdf` returns `ImageToPdfResult?`) and show success sheet with “X pages, Y skipped” when non-null.

**Phase 3 – Isolate (optional)** *(done)*  
1. Added top-level `_buildPdfInIsolate(_IsolatePdfPayload)` returning `_IsolatePdfResult` (bytes + counts); runs via `compute()`.  
2. In the service, when `imagePaths.length >= ImageToPdfService.isolateThreshold` (20), use isolate path: `compute(_buildPdfInIsolate, payload)`, then main isolate writes file and returns `ImageToPdfResult`.  
3. Small lists (< 20) still use main-isolate path with per-page [onProgress]; large lists show indeterminate “Creating PDF…” in the UI.

**Phase 4 – Thumbnails (optional)** *(done)*  
1. Added `ImageThumbnailCache` in `lib/services/image_thumbnail_cache.dart`: in-memory LRU cache (max 100 entries), thumbnails generated in isolate via `compute(generateThumbnailInIsolate, path)` using the `image` package (decode → copyResize 112×112 → encodeJpg).  
2. Provided at app level; list tiles use `getThumbnail` in a FutureBuilder: placeholder while loading, `Image.memory` when ready, fallback to `Image.file` on error or cache miss.

---

## 10. Summary Table

| Improvement | Effort | Impact | Recommendation |
|-------------|--------|--------|----------------|
| **ViewModel** | Medium | High (testability, consistency with app) | Do; aligns with PdfReaderViewModel and timetable. |
| **Inject service** | Low | Medium (testing, flexibility) | Do; quick win. |
| **Isolate for PDF** | Medium | Medium (no jank on large PDFs) | Do if you care about 20+ images; otherwise lower priority. |
| **Thumbnails / cache** | Medium | Low–Medium (smooth list with many images) | Do if you see jank with 50+ images. |
| **Feature folder** | Low | Low (organization) | Optional. |

If you tell me which phase you want first (e.g. “Phase 1 only” or “Phase 1 + 2”), I can outline exact code changes or implement them step by step in the repo.
