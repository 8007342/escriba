import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../common.dart';

/// What is unchecked in the praise, under "What is beta".
List<Widget> betaRows(BuildContext context, SettingsViewModel vm) => const [
  PencilLine(
    'praise in languages other than English, Spanish and French: no native reader has checked it yet',
    key: Key('beta-praise'),
  ),
];
