import 'package:flutter_test/flutter_test.dart';
import 'package:prompt_library/shared/utils/date_formatter.dart';
import 'package:prompt_library/shared/utils/prompt_variables.dart';

void main() {
  group('PromptVariables', () {
    test('finds unique names in order', () {
      expect(
        PromptVariables.find('A {{ subject }} in {{place}} with {{subject}}'),
        <String>['subject', 'place'],
      );
    });

    test('fills values and keeps empty placeholders', () {
      expect(
        PromptVariables.fill('{{a}} and {{ b }}', <String, String>{'a': 'one'}),
        'one and {{ b }}',
      );
    });

    test('estimates tokens', () {
      expect(PromptVariables.estimateTokens('12345678'), 2);
    });
  });

  group('DateFormatter.relative', () {
    final DateTime now = DateTime(2026, 12, 17, 15);

    test('recent times', () {
      expect(DateFormatter.relative(now, now: now), 'Just now');
      expect(
        DateFormatter.relative(
          now.subtract(const Duration(minutes: 5)),
          now: now,
        ),
        '5m ago',
      );
      expect(
        DateFormatter.relative(
          now.subtract(const Duration(hours: 3)),
          now: now,
        ),
        '3h ago',
      );
    });

    test('days', () {
      expect(
        DateFormatter.relative(DateTime(2026, 12, 16, 23), now: now),
        'Yesterday',
      );
      expect(
        DateFormatter.relative(DateTime(2026, 12, 13), now: now),
        '4d ago',
      );
      expect(DateFormatter.relative(DateTime(2026, 11, 2), now: now), 'Nov 2');
    });
  });
}
