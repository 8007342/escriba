/// "But I wrote it right!": writing that was refused and that the learner
/// holds to be right. It is kept on this device only, a few pieces at most,
/// and nothing here sends it anywhere: the learner can look at it, delete it,
/// or save it as a file and do with that what they like. It changes no verdict
/// and no level.
library;

import 'package:flutter/foundation.dart';

import '../bench/bench_file.dart';
import '../storage/storage.dart';

class Disputes extends ChangeNotifier {
  Disputes(this._repo);

  final Repository _repo;
  static const _key = 'disputes';

  /// The oldest goes when there are more.
  static const most = 20;

  List<BenchRecord> _records = const [];
  Future<void>? _loading;

  /// The newest first.
  List<BenchRecord> get records => _records;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    final stored = await _repo.pref(_key);
    _records = [
      if (stored is List)
        for (final j in stored)
          ?_read(j),
    ];
    notifyListeners();
  }

  /// A record this version cannot read is left out.
  static BenchRecord? _read(Object? j) {
    try {
      return BenchRecord.fromJson((j as Map).cast<String, Object?>());
    } on Object {
      return null;
    }
  }

  Future<void> add(BenchRecord r) async {
    await load();
    await _keep([r, ..._records.take(most - 1)]);
  }

  Future<void> remove(BenchRecord r) => _keep([for (final x in _records) if (!identical(x, r)) x]);

  Future<void> _keep(List<BenchRecord> l) async {
    _records = l;
    notifyListeners();
    await _repo.putPref(_key, l.isEmpty ? null : [for (final x in l) x.toJson()]);
  }

  /// Everything was erased.
  void erased() {
    _records = const [];
    _loading = null;
    notifyListeners();
  }

  /// As a file of the pen bench, one piece a line.
  String encode(Map<String, Object?> device) => BenchFile(device: device, records: _records).encode();
}
