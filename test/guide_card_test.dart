import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:survival_sentinel/models/survey_tree.dart';
import 'package:survival_sentinel/utils/theme.dart';
import 'package:survival_sentinel/widgets/guide_card.dart';

/// Fold 7 bulgusu: adım numarasının noktası alt satıra kayıp madde işareti
/// gibi görünüyordu. Numara her yazı ölçeğinde tek satır kalmalı.
void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('adım numarası tek satır (yazı x$scale)', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final text = SurveyTrees.answers['flood_car']!.toSkillText();
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
              size: const Size(412, 915),
              textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: GuideCard(
                  theme: HavenTheme.normal, text: text, timestamp: '00:00'),
            ),
          ),
        ),
      ));
      for (final n in ['01.', '02.', '03.', '04.']) {
        final f = find.text(n);
        expect(f, findsOneWidget, reason: n);
        final h = tester.getSize(f).height;
        expect(h, lessThan(15 * 1.5 * scale * 1.5), reason: '$n h=$h');
      }
    });
  }

  testWidgets('kaynaksız yanıt etiketi ve hafıza notu görünür', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: GuideCard(
            theme: HavenTheme.normal,
            text: 'Genel bilgiyle cevap.',
            timestamp: '00:00',
            unverified: true,
            footnote: 'HAFIZA NOTU',
          ),
        ),
      ),
    ));
    expect(find.byKey(const ValueKey('unverified-stamp')), findsOneWidget);
    expect(find.text('HAFIZA NOTU'), findsOneWidget);
  });
}
