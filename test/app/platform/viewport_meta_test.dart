import 'package:escriba/app/platform/viewport_meta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('writing viewport (ink-capture: touches land under the finger on iOS)', () {
    test("the engine's replacement tag gets viewport-fit=cover and no zoom back", () {
      const engine = 'width=device-width, initial-scale=1.0, maximum-scale=5.0';
      expect(isWritingViewport(engine), isFalse);
      final fixed = writingViewportContent(engine);
      final m = parseViewport(fixed);
      expect(m['viewport-fit'], 'cover');
      expect(m['user-scalable'], 'no');
      expect(m['maximum-scale'], '1');
      expect(m['initial-scale'], '1');
      expect(m['width'], 'device-width');
      expect(isWritingViewport(fixed), isTrue);
    });

    test("index.html's own tag already says it all and is left unchanged", () {
      const page = 'width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover';
      expect(isWritingViewport(page), isTrue);
      expect(parseViewport(writingViewportContent(page)), parseViewport(page));
    });

    test('unknown descriptors are kept, missing and empty content handled', () {
      expect(parseViewport(writingViewportContent('height=device-height; shrink-to-fit=no'))['shrink-to-fit'], 'no');
      expect(isWritingViewport(writingViewportContent(null)), isTrue);
      expect(isWritingViewport(''), isFalse);
    });

    test('a scrolled, offset or zoomed viewport is displaced; an aligned one is not', () {
      expect(viewportDisplacement(scrollX: 0, scrollY: 0), isNull);
      expect(viewportDisplacement(scrollX: 0, scrollY: 0.2, visualOffsetTop: 0.3), isNull);
      expect(viewportDisplacement(scrollX: 0, scrollY: 38), (x: 0.0, y: 38.0));
      expect(viewportDisplacement(scrollX: 0, scrollY: 0, visualOffsetTop: 47), (x: 0.0, y: 47.0));
      expect(viewportDisplacement(scrollX: 0, scrollY: 0, scale: 1.5), isNotNull);
    });
  });
}
