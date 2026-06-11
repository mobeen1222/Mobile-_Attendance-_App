import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/data_provider.dart';
import 'services/connectivity_service.dart';
import 'widgets/auth_wrapper.dart';

void main() async {
  // Ensure Flutter bindings are initialized before Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ─── Enable Firestore Offline Persistence ─────────────────
  // This enables Firestore's built-in local LevelDB cache so that:
  //   • Reads return cached data when the device is offline.
  //   • Writes are queued locally and sync automatically on reconnect.
  //   • Real-time streams continue to emit cached documents offline.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Lock orientation to portrait (optional — remove for tablet support)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Set system UI overlay style to match the dark theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0D1B2A),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const SaapmsApp());
}

class SaapmsApp extends StatelessWidget {
  const SaapmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ─── Connectivity Provider ───────────────────────────
        // Monitors network state — used by OfflineBanner and error handlers.
        ChangeNotifierProvider<ConnectivityService>(
          create: (_) => ConnectivityService(),
        ),

        // ─── Auth Provider ──────────────────────────────────
        // Manages login state, user role, and auth operations.
        // Initialized once at app root — available everywhere via
        // context.read<AuthProvider>() or context.watch<AuthProvider>().
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider<DataProvider>(
          create: (_) => DataProvider(),
        ),

        // ─── Add more providers below as the app grows ──────
        // ChangeNotifierProvider<ClassProvider>(create: (_) => ClassProvider()),
        // ChangeNotifierProvider<AttendanceProvider>(create: (_) => AttendanceProvider()),
        // ChangeNotifierProvider<MarksProvider>(create: (_) => MarksProvider()),
      ],
      child: MaterialApp(
        title: 'SAAPMS',
        debugShowCheckedModeBanner: false,

        // ─── Theme ────────────────────────────────────────────
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0D1B2A),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2196F3),
            brightness: Brightness.dark,
            surface: const Color(0xFF1B2D45),
          ),
          fontFamily: 'Roboto',
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF0D1B2A),
            elevation: 0,
            centerTitle: true,
            titleTextStyle: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2196F3),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white.withOpacity(0.06),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          snackBarTheme: SnackBarThemeData(
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),

        // ─── Root Widget ──────────────────────────────────────
        // AuthWrapper listens to AuthProvider and decides:
        //   - Show splash while initializing
        //   - Show LoginScreen if unauthenticated
        //   - Show HODHomeScreen if role == hod
        //   - Show TeacherHomeScreen if role == teacher
        home: const AuthWrapper(),
      ),
    );
  }
}
