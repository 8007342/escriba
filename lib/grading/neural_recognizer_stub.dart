/// Non-web factory returning [LocalNeuralRecognizer].
library;

import 'neural_recognizer.dart';

NeuralRecognizer createPlatformNeuralRecognizer() => LocalNeuralRecognizer();
