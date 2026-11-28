/// Thin Flutter loader for the bundled content packs.
library;

import 'package:flutter/services.dart';

import 'catalog.dart';

const String contentAssetDir = 'assets/content';

/// Loads every pack listed in `assets/content/index.json`.
Future<Catalog> loadBundledCatalog({AssetBundle? bundle}) {
  final b = bundle ?? rootBundle;
  return Catalog.load((file) => b.loadString('$contentAssetDir/$file'));
}
