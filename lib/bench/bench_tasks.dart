/// What the pen bench asks for: the same things in the same order on every
/// computer, so that two recordings can be compared.
library;

/// Something to write, in the track that judges it.
typedef BenchTask = ({String text, String track});

List<BenchTask> _of(String track, String texts) => [for (final t in texts.split(' ')) (text: t, track: track)];

/// About ten minutes: every letter, accent and sign of Spanish and every
/// letter of English, short words and long ones, some single letters.
final List<BenchTask> shortList = _woven([
  _of('latn-es', 'niño casa mañana él árbol lluvia café pingüino ¿qué? queso teléfono perro señor canción ¡hola! zapato aquí guitarra '
      'biblioteca sí azúcar hijo cigüeña música sábado jabón'),
  _of('latn-en', "the quick brown fox house little water jumps over lazy yellow kitchen morning vacuum letter zebra don't people exactly friend"),
  _of('latn-es', 'ñ a é g í r ó n ú e ü s á t ¿ k ¡ f'),
]);

/// For whoever goes on: as much again and more.
final List<BenchTask> longList = _woven([
  _of('latn-es', 'año español piñata pequeño rápido también después más tú yo gato llave mujer agua fuego verde blanco kilo examen trabajo '
      'hermano ventana cuchara luna leche amigo ¿cómo? ¿quién? ¡adiós! ¡olé! México Andrés periódico chocolate mariposa montaña'),
  _of('latn-en', 'dog bread queen apple happy night light school because write mountain garden seven thumb juice five will moon we is my '
      'London Friday Mary afternoon question photograph'),
  _of('latn-es', 'b c d h i j l m o p q u v w x y z'),
]);

/// The [lists] in step: each is spread evenly over the whole.
List<BenchTask> _woven(List<List<BenchTask>> lists) {
  final all = [
    for (final (k, l) in lists.indexed)
      for (final (i, t) in l.indexed) ((i + 0.5) / l.length, k, t),
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2 - b.$2);
  return [for (final (_, _, t) in all) t];
}
