/// Startup: loads the catalog and opens the learner's repository behind a
/// notebook-styled loading page, then shows the notebook.
library;

import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';

import '../content/asset_loader.dart';
import '../content/catalog.dart';
import '../notebook/opening/cover_opening.dart';
import '../notebook/paper_page.dart';
import '../notebook/paper_painter.dart';
import '../notebook/wood_painter.dart';
import '../notebook_ui/notebook_ui.dart';
import '../storage/storage.dart';
import '../storage/default_repository.dart';
import 'app.dart';
import 'e2e.dart';
import 'real_view_models.dart';
import 'script_info.dart';
import 'services.dart';
import 'view_models.dart';

/// Opens a repository: [primary] (IndexedDB) when it opens, else an
/// in-memory one. Returns it and whether it persists.
Future<(Repository, bool)> openRepository(Repository Function() primary) async {
  try {
    final r = primary();
    await r.open().timeout(const Duration(seconds: 5));
    return (r, true);
  } catch (_) {
    final m = MemoryRepository();
    await m.open();
    return (m, false);
  }
}

/// Builds the real view models (catalog + repository + engines).
Future<NotebookViewModels> startEngines({
  Future<Catalog> Function()? catalog,
  Repository Function()? repository,
  GradeFn? grade,
  RefFinder? refs,
  EstimateFn? estimate,
  String? deviceLanguage,
}) async {
  installScriptFonts();
  final cat = await (catalog ?? loadBundledCatalog)();
  E2e.log('catalog loaded scripts=${cat.scripts.length}');
  final (repo, persistent) = await openRepository(repository ?? createDefaultRepository);
  E2e.log('repository opened ${persistent ? 'idb' : 'memory'}');
  final services = await AppServices.open(
    catalog: cat,
    repo: repo,
    persistent: persistent,
    grade: grade,
    refs: refs,
    estimate: estimate,
    deviceLanguage: deviceLanguage ?? PlatformDispatcher.instance.locale.languageCode,
  );
  PaintingBinding.instance.systemFonts.addListener(services.fontsChanged);
  return realViewModels(services);
}

class EscribaBootstrap extends StatefulWidget {
  const EscribaBootstrap({super.key, this.start});

  /// Defaults to [startEngines].
  final Future<NotebookViewModels> Function()? start;

  @override
  State<EscribaBootstrap> createState() => _EscribaBootstrapState();
}

class _EscribaBootstrapState extends State<EscribaBootstrap> {
  NotebookViewModels? _vms;
  Object? _error;

  @override
  void initState() {
    super.initState();
    (widget.start ?? startEngines)().then(
      (v) => mounted ? setState(() => _vms = v) : null,
      onError: (Object e) => mounted ? setState(() => _error = e) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vms = _vms;
    return CoverOpening(
      child: vms != null
          ? EscribaApp(viewModels: vms)
          : Directionality(
              textDirection: TextDirection.ltr,
              child: LoadingNotebook(error: _error),
            ),
    );
  }
}

/// A single sheet on the desk: "opening your notebook…".
class LoadingNotebook extends StatelessWidget {
  const LoadingNotebook({super.key, this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle(
      style: const TextStyle(fontFamily: NotebookFonts.hand, color: NotebookPalette.ink, fontSize: 18),
      child: Stack(
        children: [
          const Positioned.fill(child: RasterizedPaint(painter: WoodPainter())),
          Center(
            child: SizedBox(
              width: 340,
              height: 260,
              child: PaperPage(
                side: PageSide.single,
                number: 0,
                child: RuledPage(
                  scroll: false,
                  children: [
                    HandText('escriba', title: true),
                    if (error == null)
                      const HandText('opening your notebook…', key: Key('loading'))
                    else
                      HandText("the notebook didn't open: $error", color: NotebookPalette.redPen),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
