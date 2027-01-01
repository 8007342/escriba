/// Startup: loads the catalog and opens the learner's repository behind the
/// closed notebook, which then opens onto the exercise last used.
library;

import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';

import '../content/asset_loader.dart';
import '../content/catalog.dart';
import '../notebook/notebook.dart' show NotebookPlace;
import '../notebook/opening/cover_opening.dart';
import '../scribbles/library.dart' show ScribbleLibrary;
import '../storage/storage.dart';
import '../storage/default_repository.dart';
import '../sync/cloud_sharing.dart';
import 'platform/status_bar_room.dart';
import 'app.dart';
import 'e2e.dart';
import 'real_view_models.dart';
import 'script_info.dart';
import 'section.dart';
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

/// Off until two devices have shared through the real iCloud
/// (openspec/changes/progress-sync). To try it: --dart-define=ESCRIBA_SHARE=true
const sharingReady = bool.fromEnvironment('ESCRIBA_SHARE');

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
  // Only where there is iCloud, and never from a store that is gone tomorrow.
  final sharing = sharingReady && persistent && !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  final services = await AppServices.open(
    catalog: cat,
    repo: repo,
    persistent: persistent,
    grade: grade,
    refs: refs,
    estimate: estimate,
    deviceLanguage: deviceLanguage ?? PlatformDispatcher.instance.locale.languageCode,
    sharing: sharing,
  );
  // Not waited for: the notebook opens the same without iCloud.
  if (sharing) unawaited(CloudSharing(services).start());
  services.sentencesOf = ScribbleLibrary.loadSentences;
  PaintingBinding.instance.systemFonts.addListener(services.fontsChanged);
  return realViewModels(services);
}

/// Whether [PracticeLeaf.scribble] has a page to open on; without, a stored
/// scribble opens the mixed practice.
const scribblePageReady = true;

/// Where the cover opens: the exercise last used, never another section.
NotebookPlace openingPlace(PracticeViewModel practice, {bool scribbles = scribblePageReady}) {
  var leaf = practice.openLeaf;
  if (leaf == PracticeLeaf.scribble && !scribbles) {
    practice.setMode(PracticeMode.mix);
    leaf = PracticeLeaf.now;
  }
  return (section: Section.practice, leaf: leaf);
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
  NotebookPlace? _place;
  bool? _leftHanded;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _vms?.practice.removeListener(_handChanged);
    super.dispose();
  }

  void _start() {
    Future.sync(widget.start ?? startEngines).then(
      (v) {
        if (!mounted) return;
        // Nothing is read aloud or checked behind the cover.
        v.practice.setCardShown(false);
        v.practice.addListener(_handChanged);
        setState(() {
          _place = openingPlace(v.practice);
          _leftHanded = v.practice.quickSettings.pen.leftHanded;
          _vms = v;
        });
      },
      onError: (Object e) => mounted ? setState(() => _error = e) : null,
    );
  }

  void _retry() {
    setState(() => _error = null);
    _start();
  }

  /// The closed notebook of the next start lies where this hand has it.
  void _handChanged() {
    final left = _vms!.practice.quickSettings.pen.leftHanded;
    if (left != _leftHanded) setState(() => _leftHanded = left);
  }

  @override
  Widget build(BuildContext context) {
    final vms = _vms;
    return StatusBarRoom(
      child: CoverOpening(
        open: vms == null ? null : (reveal) => EscribaApp(viewModels: vms, initial: _place, reveal: reveal),
        leftHanded: _leftHanded,
        error: _error,
        onRetry: _retry,
      ),
    );
  }
}
