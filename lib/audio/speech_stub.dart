/// Non-web platform factory returning [StubSpeechService].
library;

import 'speech_service.dart';

SpeechService createPlatformSpeechService() => StubSpeechService();
