/// Local offline browser TTS & phonological binding library.
library;

export 'speech_scheduler.dart';
export 'speech_service.dart';
export 'spoken.dart';
export 'voice_library.dart' show VoiceOffer;
export 'speech_native.dart' if (dart.library.js_interop) 'speech_web.dart';
