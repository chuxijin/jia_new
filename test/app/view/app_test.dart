import 'package:flutter_test/flutter_test.dart';
import 'package:jia/app/app.dart';

void main() {
  group('App', () {
    testWidgets('renders ItemsPage', (tester) async {
      await tester.pumpWidget(const App());
      expect(find.text('家'), findsOneWidget);
    });
  });
}
