import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'firebase_options.dart';
import 'models/user_role.dart';
import 'providers/auth_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/settings_provider.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final settings = await SettingsProvider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProxyProvider<AuthProvider, SettingsProvider>(
          create: (_) => settings,
          update: (_, auth, s) => (s ?? settings)
            ..updateUser(auth.isAuthenticated ? auth.user?.uid : null),
        ),
        // Favorites follow the session: only a signed-in traveler has any
        ChangeNotifierProxyProvider<AuthProvider, FavoritesProvider>(
          create: (_) => FavoritesProvider(),
          update: (_, auth, favorites) {
            final provider = favorites ?? FavoritesProvider();
            provider.updateUser(
              auth.isAuthenticated && auth.role == UserRole.traveler
                  ? auth.user?.uid
                  : null,
            );
            return provider;
          },
        ),
      ],
      child: const TravelMateApp(),
    ),
  );
}

class TravelMateApp extends StatelessWidget {
  const TravelMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode =
    context.select<SettingsProvider, ThemeMode>((s) => s.themeMode);

    return MaterialApp(
      title: 'TravelMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}