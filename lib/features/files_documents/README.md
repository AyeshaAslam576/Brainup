# Files & Documents Module

Clean architecture, feature-based structure for the student productivity app.
Offline-first, high performance, enterprise-grade UX.

## Folder Structure

```
lib/features/files_documents/
├── README.md                    # This file
├── pdf_viewer/                  # Feature: PDF Viewer (offline-first)
│   ├── screens/
│   │   └── pdf_viewer_screen.dart
│   ├── viewmodels/
│   │   └── pdf_viewer_viewmodel.dart
│   └── widgets/                 # Feature-specific widgets (toolbar, thumbnails, etc.)
│       └── .gitkeep
├── services/                    # Shared services for the module
│   └── pdf_viewer_service.dart
├── models/                      # Shared domain models
│   └── pdf_document_model.dart
│
│   # Future features (scalable):
│   # pdf_editor/               # Edit, merge, split
│   # pdf_annotate/              # Annotations, highlights
│   # pdf_watermark/             # Add/remove watermark
```

## Conventions

- **State management:** Provider (ChangeNotifier)
- **No AI** in this module
- **Offline-first:** All core PDF operations work without network
- **Services:** Business logic; ViewModels orchestrate and expose state for UI

## Dependencies (to add when implementing UI)

- Consider: `syncfusion_flutter_pdfviewer` or `native_pdf_view` / `pdfx` for rendering
- Local storage via existing `FileStorageService` or module-specific paths
