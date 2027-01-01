import CloudKit
import CryptoKit
import Flutter

/// Keeps the learner's progress in their own private iCloud database. This
/// side only carries named texts; what they mean, and which of two wins, is
/// decided in lib/sync. Design: openspec/changes/progress-sync.
///
/// From Dart: start {newAccount}, send {docs}, remove {names}, erase,
/// discard, forget, sync, stop. To Dart: received {name: text}, which answers true once everything
/// is stored, and state {name}.
final class CloudChannel: NSObject {
  private let channel: FlutterMethodChannel
  private var cloud: AnyObject?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "escriba/cloud", binaryMessenger: messenger)
    super.init()
    // The channel keeps this object: the handler refers to it.
    channel.setMethodCallHandler { self.handle($0, $1) }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    // Apple's sync engine began with iOS 17.
    guard #available(iOS 17.0, *) else { return result("unsupported") }
    let args = call.arguments as? [String: Any] ?? [:]
    let cloud = self.cloud as? ProgressCloud ?? ProgressCloud(channel: channel)
    self.cloud = cloud
    Task { @MainActor in
      switch call.method {
      case "start": result(await cloud.start(newAccount: args["newAccount"] as? Bool ?? false))
      case "send":
        await cloud.send(args["docs"] as? [String: String] ?? [:])
        result(nil)
      case "remove":
        await cloud.remove(args["names"] as? [String] ?? [])
        result(nil)
      case "erase":
        await cloud.erase()
        result(nil)
      case "discard":
        await cloud.discard()
        result(nil)
      case "forget":
        await cloud.forget()
        result(nil)
      case "sync":
        await cloud.sync()
        result(nil)
      case "stop":
        await cloud.stop()
        result(nil)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// What is known of one record.
private struct Entry: Codable {
  var name: String
  /// Waiting to be sent.
  var pending: String?
  /// What iCloud had last.
  var known: String?
  /// CloudKit's own fields of that version; without them a save would
  /// pretend that there is none.
  var fields: Data?
  /// The format iCloud has. A newer one than ours is left alone.
  var version = 0
}

@available(iOS 17.0, *)
private actor ProgressCloud: CKSyncEngineDelegate {
  private static let version = 1
  private static let type = "Progress"
  private static let zone = CKRecordZone.ID(zoneName: "Progress")

  private let channel: FlutterMethodChannel
  private let folder = URL.applicationSupportDirectory.appending(path: "cloud")
  private var engine: CKSyncEngine?
  private var entries: [CKRecord.ID: Entry] = [:]
  /// Dart could not store something. Until the next start the place up to
  /// which iCloud was read is not kept, so that it comes again.
  private var lost = false

  init(channel: FlutterMethodChannel) { self.channel = channel }

  // MARK: From Dart

  func start(newAccount: Bool) async -> String {
    if newAccount { forget() }
    if engine != nil { return "on" }
    try? FileManager.default.createDirectory(at: folder.appending(path: "records"), withIntermediateDirectories: true)
    load()
    lost = false
    let container = CKContainer(identifier: "iCloud.escriba.tlatoani.net")
    guard let status = try? await container.accountStatus(), status == .available else { return "noAccount" }
    guard let user = try? await container.userRecordID().recordName else { return "offline" }
    if let before = read("user").map({ String(decoding: $0, as: UTF8.self) }), before != user { return "otherAccount" }
    write(Data(user.utf8), "user")
    // Another call may have got here while this one waited.
    if engine != nil { return "on" }
    let place = read("place").flatMap { try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: $0) }
    let engine = CKSyncEngine(.init(database: container.privateCloudDatabase, stateSerialization: place, delegate: self))
    self.engine = engine
    if place == nil { engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: Self.zone))]) }
    engine.state.add(pendingRecordZoneChanges: entries.filter { $0.value.pending != nil }.map { .saveRecord($0.key) })
    return "on"
  }

  func send(_ docs: [String: String]) {
    for (name, text) in docs {
      let id = Self.id(name)
      var entry = entries[id] ?? Entry(name: name)
      if entry.version > Self.version { continue }
      let same = entry.known == text
      if same && entry.pending == nil { continue }
      entry.pending = same ? nil : text
      keep(entry, id)
      if same {
        engine?.state.remove(pendingRecordZoneChanges: [.saveRecord(id)])
      } else {
        engine?.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
      }
    }
  }

  func remove(_ names: [String]) { delete(names.map(Self.id)) }

  /// What waits is from before everything was erased on another device.
  func discard() {
    for (id, old) in entries where old.pending != nil {
      engine?.state.remove(pendingRecordZoneChanges: [.saveRecord(id)])
      var entry = old
      entry.pending = nil
      keep(entry, id)
    }
  }

  func erase() { delete(Array(entries.keys)) }

  func sync() async {
    try? await engine?.fetchChanges()
    try? await engine?.sendChanges()
  }

  func stop() async {
    let old = engine
    engine = nil
    await old?.cancelOperations()
  }

  private func delete(_ ids: [CKRecord.ID]) {
    for id in ids where (entries[id]?.version ?? 0) <= Self.version {
      engine?.state.remove(pendingRecordZoneChanges: [.saveRecord(id)])
      engine?.state.add(pendingRecordZoneChanges: [.deleteRecord(id)])
      drop(id)
    }
  }

  // MARK: The sync engine

  func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
    // One that was stopped has nothing more to say.
    guard syncEngine === engine else { return }
    switch event {
    case .stateUpdate(let e):
      if !lost, let data = try? JSONEncoder().encode(e.stateSerialization) { write(data, "place") }
    case .accountChange(let e):
      switch e.changeType {
      case .signIn(let user): await account(user)
      case .switchAccounts(_, let user): await account(user)
      case .signOut:
        engine = nil
        await tell("noAccount")
      @unknown default: break
      }
    case .fetchedDatabaseChanges(let e):
      guard let gone = e.deletions.first(where: { $0.zoneID == Self.zone }) else { return }
      if gone.reason == .encryptedDataReset { again(syncEngine) } else { await deletedByLearner() }
    case .fetchedRecordZoneChanges(let e):
      for d in e.deletions {
        guard var entry = entries[d.recordID] else { continue }
        entry.known = nil
        entry.fields = nil
        if entry.pending == nil { drop(d.recordID) } else { keep(entry, d.recordID) }
      }
      await take(e.modifications.map(\.record))
    case .sentRecordZoneChanges(let e):
      for record in e.savedRecords { saved(record, syncEngine) }
      await failed(e.failedRecordSaves, syncEngine)
    default: break
    }
  }

  func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async
    -> CKSyncEngine.RecordZoneChangeBatch?
  {
    guard syncEngine === engine else { return nil }
    let scope = context.options.scope
    let changes = syncEngine.state.pendingRecordZoneChanges.filter { scope.contains($0) }
    return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: changes) { id in
      if let record = await self.record(id) { return record }
      syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(id)])
      return nil
    }
  }

  private func record(_ id: CKRecord.ID) -> CKRecord? {
    guard let entry = entries[id], let text = entry.pending else { return nil }
    let record = entry.fields.flatMap(Self.record) ?? CKRecord(recordType: Self.type, recordID: id)
    record["v"] = Self.version
    // Encrypted with the learner's own key.
    record.encryptedValues["name"] = entry.name
    record.encryptedValues["doc"] = text
    return record
  }

  private func saved(_ record: CKRecord, _ engine: CKSyncEngine) {
    guard var entry = entries[record.recordID] else { return }
    entry.fields = Self.fields(record)
    entry.known = record.encryptedValues["doc"]
    entry.version = Self.version
    // It may have changed again while it was on its way.
    if entry.pending == entry.known { entry.pending = nil }
    keep(entry, record.recordID)
    if entry.pending != nil { engine.state.add(pendingRecordZoneChanges: [.saveRecord(record.recordID)]) }
  }

  private func failed(_ saves: [CKSyncEngine.Event.SentRecordZoneChanges.FailedRecordSave], _ engine: CKSyncEngine) async {
    var newer: [CKRecord] = []
    for f in saves {
      let id = f.record.recordID
      switch f.error.code {
      case .serverRecordChanged:
        if let record = f.error.serverRecord { newer.append(record) }
      case .unknownItem:
        guard var entry = entries[id] else { continue }
        entry.fields = nil
        entry.known = nil
        keep(entry, id)
        engine.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
      case .zoneNotFound: return again(engine)
      case .userDeletedZone: return await deletedByLearner()
      case .quotaExceeded: await tell("full")
      // Without a network and the like the engine tries again by itself;
      // anything else waits, still pending, for the next start.
      default: NSLog("escriba cloud: not saved, CKError %d", f.error.code.rawValue)
      }
    }
    await take(newer)
  }

  /// Hands over what iCloud has. Dart merges, and sends again what it then
  /// holds differently.
  private func take(_ records: [CKRecord]) async {
    var docs: [String: String] = [:]
    for record in records {
      guard let name: String = record.encryptedValues["name"], let text: String = record.encryptedValues["doc"] else { continue }
      var entry = entries[record.recordID] ?? Entry(name: name)
      entry.fields = Self.fields(record)
      entry.known = text
      entry.version = record["v"] as? Int ?? 1
      if entry.version > Self.version {
        entry.pending = nil
      } else {
        docs[name] = text
      }
      keep(entry, record.recordID)
    }
    if docs.isEmpty { return }
    let all = docs
    let stored = await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
      DispatchQueue.main.async { [channel] in
        channel.invokeMethod("received", arguments: all) { done.resume(returning: $0 as? Bool ?? false) }
      }
    }
    if !stored { lost = true }
  }

  // MARK: Accounts

  private func account(_ user: CKRecord.ID) async {
    let before = read("user").map { String(decoding: $0, as: UTF8.self) }
    if before == nil || before == user.recordName { return }
    // Two people's progress is not mixed: nothing is sent until the learner
    // says so.
    engine = nil
    await tell("otherAccount")
  }

  /// The learner deleted Escriba's data in the iCloud settings. It is not
  /// put back behind their back; the device keeps its own.
  private func deletedByLearner() async {
    engine = nil
    forget()
    await tell("deleted")
  }

  /// The zone is gone, but not by the learner's wish: everything once more.
  private func again(_ engine: CKSyncEngine) {
    engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: Self.zone))])
    for (id, old) in entries where old.version <= Self.version {
      guard let text = old.pending ?? old.known else { continue }
      keep(Entry(name: old.name, pending: text), id)
      engine.state.add(pendingRecordZoneChanges: [.saveRecord(id)])
    }
  }

  private func tell(_ state: String) async {
    await MainActor.run { [channel] in channel.invokeMethod("state", arguments: state) }
  }

  // MARK: On the device

  /// Names may hold any letters and CloudKit's may not; and it can read them.
  private static func id(_ name: String) -> CKRecord.ID {
    let hash = SHA256.hash(data: Data(name.utf8)).map { String(format: "%02x", $0) }.joined()
    return CKRecord.ID(recordName: hash, zoneID: zone)
  }

  private static func fields(_ record: CKRecord) -> Data {
    let coder = NSKeyedArchiver(requiringSecureCoding: true)
    record.encodeSystemFields(with: coder)
    return coder.encodedData
  }

  private static func record(_ fields: Data) -> CKRecord? {
    guard let coder = try? NSKeyedUnarchiver(forReadingFrom: fields) else { return nil }
    coder.requiresSecureCoding = true
    return CKRecord(coder: coder)
  }

  private func file(_ id: CKRecord.ID) -> URL { folder.appending(path: "records/\(id.recordName)") }

  private func keep(_ entry: Entry, _ id: CKRecord.ID) {
    entries[id] = entry
    try? JSONEncoder().encode(entry).write(to: file(id), options: .atomic)
  }

  private func drop(_ id: CKRecord.ID) {
    entries[id] = nil
    try? FileManager.default.removeItem(at: file(id))
  }

  private func load() {
    entries = [:]
    let files = (try? FileManager.default.contentsOfDirectory(at: folder.appending(path: "records"), includingPropertiesForKeys: nil)) ?? []
    for f in files {
      guard let data = try? Data(contentsOf: f), let entry = try? JSONDecoder().decode(Entry.self, from: data) else { continue }
      entries[Self.id(entry.name)] = entry
    }
  }

  /// As if iCloud had never been asked.
  func forget() {
    engine = nil
    entries = [:]
    try? FileManager.default.removeItem(at: folder)
  }

  private func read(_ name: String) -> Data? { try? Data(contentsOf: folder.appending(path: name)) }

  private func write(_ data: Data, _ name: String) { try? data.write(to: folder.appending(path: name), options: .atomic) }
}
