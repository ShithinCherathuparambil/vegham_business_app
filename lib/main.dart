import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/auth/domain/auth_entities.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/shop/domain/shop_entities.dart';
import 'features/shop/presentation/cubit/shop_status_cubit.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Optional .env file; continue with defaults if absent.
  }
  await Hive.initFlutter();
  await configureDependencies();
  runApp(const VeghamBusinessApp());
}

class VeghamBusinessApp extends StatelessWidget {
  const VeghamBusinessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => AuthCubit(getIt<AuthRepository>())..bootstrap(),
        ),
        BlocProvider(
          create: (_) => ShopStatusCubit(getIt<ShopRepository>()),
        ),
        BlocProvider(
          create: (_) => ThemeCubit()..load(),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return MaterialApp.router(
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: const [Locale('en', ''), Locale('es', '')],
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
                routerConfig: appRouter,
                title: 'Vegham Business',
                debugShowCheckedModeBanner: false,
              );
            },
          );
        },
      ),
    );
  }
}
