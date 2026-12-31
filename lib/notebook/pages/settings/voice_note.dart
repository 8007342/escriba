import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../common.dart';

/// Under "My data": where the voice comes from. The iPad app only has the
/// device's voices.
List<Widget> rows(BuildContext context, SettingsViewModel vm, {bool web = kIsWeb}) => [
  if (web)
    const PencilLine(
      'if this device has no voice for a language, the browser may read the lesson with an online one',
      key: Key('voice-note'),
    ),
];
