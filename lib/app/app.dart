import 'package:material_ui/material_ui.dart';

import '../notebook/desk.dart';
import '../notebook/notebook.dart' show Notebook, NotebookPlace;
import '../notebook_ui/theme.dart';
import 'mock_view_models.dart';
import 'view_models.dart';

/// Root widget. Everything on screen is the desk and the notebook; there
/// are no Material controls. MaterialApp is kept only for localizations
/// and the text-editing plumbing other modules may need.
class EscribaApp extends StatelessWidget {
  EscribaApp({super.key, NotebookViewModels? viewModels, this.initial, this.reveal}) : viewModels = viewModels ?? mockViewModels();

  /// The engines behind the pages (mock data until integration).
  final NotebookViewModels viewModels;

  /// See [Notebook].
  final NotebookPlace? initial;
  final Animation<double>? reveal;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Escriba',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: NotebookFonts.hand,
        colorScheme: ColorScheme.fromSeed(seedColor: NotebookPalette.ink),
        useMaterial3: true,
      ),
      home: Material(
        type: MaterialType.transparency,
        child: DefaultTextStyle(
          style: const TextStyle(
            fontFamily: NotebookFonts.hand,
            fontFamilyFallback: NotebookFonts.fallback,
            color: NotebookPalette.ink,
            fontSize: 18,
            decoration: TextDecoration.none,
          ),
          child: PaperScale.fromSystem(child: Desk(viewModels: viewModels, initial: initial, reveal: reveal)),
        ),
      ),
    );
  }
}
