import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/theme/app_theme.dart';
import 'core/widgets/brand_logo.dart';
import 'core/widgets/home_shell.dart';
import 'features/home_widget/domain/usecases/publish_widget_snapshot.dart';
import 'features/shop/presentation/cubit/shop_profile_cubit.dart';
import 'features/shop/presentation/pages/shop_setup_page.dart';
import 'injection_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr');
  configureDependencies();
  runApp(const StockDzApp());
}

class StockDzApp extends StatefulWidget {
  const StockDzApp({super.key});

  @override
  State<StockDzApp> createState() => _StockDzAppState();
}

class _StockDzAppState extends State<StockDzApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sl<PublishWidgetSnapshot>()();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// When the owner leaves the app (after a sale, a payment…), the home-screen
  /// widget gets the new figures.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) sl<PublishWidgetSnapshot>()();
  }

  @override
  Widget build(BuildContext context) {
    // Above the Navigator, so every pushed page can read the shop profile too.
    return BlocProvider.value(
      value: sl<ShopProfileCubit>()..load(),
      child: MaterialApp(
        title: 'Stock DZ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        // French first; Arabic switches the whole UI to right-to-left.
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr'), Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const _AppGate(),
      ),
    );
  }
}

/// Shows the first-run setup until the owner has entered the shop's identity.
class _AppGate extends StatelessWidget {
  const _AppGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShopProfileCubit, ShopProfileState>(
      buildWhen: (a, b) => a.loaded != b.loaded || (a.profile == null) != (b.profile == null),
      builder: (context, state) {
        if (!state.loaded) return const Scaffold(body: Center(child: BrandLogo(size: 112)));
        if (state.profile == null) return const ShopSetupPage(onboarding: true);
        return const HomeShell();
      },
    );
  }
}
