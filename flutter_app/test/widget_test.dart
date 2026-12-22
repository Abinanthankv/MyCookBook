import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mycookbook/main.dart';
import 'package:mycookbook/providers/cookbook_provider.dart';
import 'package:mycookbook/providers/theme_provider.dart';

void main() {
  testWidgets('MyCookBookApp renders adaptive shell', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => CookbookProvider()),
        ],
        child: const MyCookBookApp(),
      ),
    );

    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Collections'), findsOneWidget);
    expect(find.text('Shopping'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
