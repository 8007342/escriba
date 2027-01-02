/// The few words of the first page, for a screen reader alone: nothing of
/// them is written on the page.
library;

class HelloWords {
  const HelloWords._(this.draw, this.figure, this.goOn, this.check, this.erase, this.again, this.missing, this.done);

  static HelloWords of(String language) => _all[language] ?? _all['en']!;

  final String draw, figure, goOn, check, erase, again, missing, done;

  static const _all = {
    'en': HelloWords._(
      'Writing box. Watch the red strokes, then draw the axolotl: a round head, two eyes, a smile, and three feathery gills on each side.',
      'an axolotl',
      'go on without drawing',
      'check',
      'erase',
      'show the strokes again',
      'Something is still missing. Watch the red strokes.',
      'There it is, your axolotl! On we go.',
    ),
    'es': HelloWords._(
      'Recuadro para escribir. Mira los trazos rojos y luego dibuja el ajolote: una cabeza redonda, dos ojos, una sonrisa y tres branquias plumosas a cada lado.',
      'un ajolote',
      'seguir sin dibujar',
      'revisar',
      'borrar',
      'ver los trazos otra vez',
      'Todavía falta algo. Mira los trazos rojos.',
      '¡Ahí está tu ajolote! Seguimos.',
    ),
    'fr': HelloWords._(
      "Cadre d'écriture. Regarde les traits rouges, puis dessine l'axolotl : une tête ronde, deux yeux, un sourire et trois branchies plumeuses de chaque côté.",
      'un axolotl',
      'continuer sans dessiner',
      'vérifier',
      'effacer',
      'revoir les traits',
      'Il manque encore quelque chose. Regarde les traits rouges.',
      'Le voilà, ton axolotl ! On continue.',
    ),
  };
}
