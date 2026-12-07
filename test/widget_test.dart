import 'package:flutter_test/flutter_test.dart';
import 'package:interface_scan/main.dart';
import 'package:interface_scan/screens/home/home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('opens local evaluation history without Firebase', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_done': true});

    await tester.pumpWidget(const InterfaceScanApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byTooltip('Local mode'), findsOneWidget);
  });
}
