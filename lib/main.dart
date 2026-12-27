import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/constants/app_localizations.dart';
import 'core/constants/app_strings.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/profile/providers/profile_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GoRouter.optionURLReflectsImperativeAPIs = true;
  runApp(
    const ProviderScope(
      child: ArogyavaniApp(),
    ),
  );
}

class ArogyavaniApp extends ConsumerWidget {
  const ArogyavaniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final appLang = ref.watch(profileProvider.select((s) => s.languagePreferences.appLanguage));
    AppLocalizations.setActiveLanguage(appLang);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) => KeyedSubtree(
        key: ValueKey('ma-lang-$appLang'),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

/// Backward compatibility and canonical branding alias
typedef MediAssistApp = ArogyavaniApp;
