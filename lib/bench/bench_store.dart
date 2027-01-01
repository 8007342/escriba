/// Keeps what was written until it is saved as a file: in a store of its own
/// in this browser, so that a reload or a crash loses nothing.
library;

import '../storage/storage.dart';
import 'bench_file.dart';

class BenchStore {
  BenchStore(this._repo);

  final Repository _repo;
  final List<BenchRecord> records = [];
  static const _count = 'bench.count', _place = 'bench.place';

  /// How far the list has come.
  int place = 0;
  static String _key(int i) => 'bench.$i';

  Future<void> load() async {
    place = (await _repo.pref(_place) as num?)?.toInt() ?? 0;
    final n = (await _repo.pref(_count) as num?)?.toInt() ?? 0;
    for (var i = 0; i < n; i++) {
      final j = await _repo.pref(_key(i));
      if (j is Map) records.add(BenchRecord.fromJson(j.cast<String, Object?>()));
    }
  }

  Future<void> goTo(int i) {
    place = i;
    return _repo.putPref(_place, i);
  }

  Future<void> add(BenchRecord r) async {
    records.add(r);
    await _repo.putPref(_key(records.length - 1), r.toJson());
    await _repo.putPref(_count, records.length);
  }

  /// Forgets everything (the writer has the file).
  Future<void> clear() async {
    final n = records.length;
    records.clear();
    await _repo.putPref(_count, 0);
    await goTo(0);
    for (var i = 0; i < n; i++) {
      await _repo.putPref(_key(i), null);
    }
  }
}
