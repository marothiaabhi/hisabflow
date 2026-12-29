import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'l10n/app_strings.dart';
import 'screens/home_shell.dart';
import 'state/app_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HisabFlowApp());
}

class HisabFlowApp extends StatelessWidget {
  const HisabFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppStore(),
      child: Consumer<AppStore>(
        builder: (context, store, _) {
          return MaterialApp(
            title: 'HisabFlow — Smart GST Billing',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(isHindi: store.lang == AppLang.hi),
            home: const HomeShell(),
          );
        },
      ),
    );
  }
}
