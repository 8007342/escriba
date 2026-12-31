import 'package:flutter/widgets.dart';

import '../../../app/rewards.dart' show RewardKeys;
import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';

/// "Shine on fine writing", after the calligraphy notes. Off: no effects and
/// no fire; the levels, the notes and the thermometer stay.
List<Widget> rows(BuildContext context, SettingsViewModel vm) => [
  CheckLine(
    key: const Key('setting-shine'),
    boxKey: const Key('setting-shine-box'),
    label: 'shine on fine writing',
    value: vm.setting(RewardKeys.shine) != false,
    onChanged: (v) => vm.setSetting(RewardKeys.shine, v),
  ),
  const PencilLine('the shine comes less often the more of it you earn in a day'),
];

/// What is unchecked in the praise, under "What is beta".
List<Widget> betaRows(BuildContext context, SettingsViewModel vm) => const [
  PencilLine(
    'praise in languages other than English, Spanish and French: no native reader has checked it yet',
    key: Key('beta-praise'),
  ),
];
