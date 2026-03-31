import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mydoctor_app/app.dart' as app;

void main() {
  testWidgets('shows login screen when no auth is provided', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const app.MyDoctorApp());
    await tester.pumpAndSettle();

    expect(find.text('My Doctor'), findsOneWidget);
    expect(find.textContaining('Email'), findsOneWidget);
    expect(find.text('My Doctor'), findsOneWidget);
  });
}
