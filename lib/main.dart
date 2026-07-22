import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/screens/navigation_container.dart';
import 'package:repair_pro/services/app_state.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp();
  } catch (e) {
    print("Firebase Initialization Error: $e");
    // Continue running app; if google-services.json is missing,
    // subsequent Firestore commands will throw, which is expected before Firebase setup.
  }

  runApp(const RepairProApp());
}

class RepairProApp extends StatelessWidget {
  const RepairProApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Theme colors
    const primaryAmber = Color(0xFFE65100); // Amber-Orange
    const slateDark = Color(0xFF0F172A); // Slate 900
    const slateLightDark = Color(0xFF1E293B); // Slate 800

    return ChangeNotifierProvider<AppState>(
      create: (_) => AppState(),
      child: MaterialApp(
        title: 'RepairPro',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system, // Dark/Light mode tracking
        
        // Light Theme
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: primaryAmber,
            primary: primaryAmber,
            secondary: slateLightDark,
            surface: const Color(0xFFF8FAFC), // Slate 50
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          cardTheme: CardTheme(
            color: Colors.white,
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.08),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).copyWith(
            titleLarge: GoogleFonts.outfit(
              textStyle: ThemeData.light().textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: slateDark,
                  ),
            ),
            headlineMedium: GoogleFonts.outfit(
              textStyle: ThemeData.light().textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: slateDark,
                  ),
            ),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF8FAFC),
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
          ),
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            backgroundColor: primaryAmber,
            foregroundColor: Colors.white,
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            backgroundColor: Colors.white,
            selectedItemColor: primaryAmber,
            unselectedItemColor: Color(0xFF64748B), // Slate 500
          ),
        ),

        // Dark Theme
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: primaryAmber,
            primary: primaryAmber,
            secondary: primaryAmber,
            surface: slateDark,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF020617), // Slate 950
          cardTheme: CardTheme(
            color: slateDark,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFF334155), width: 1), // Slate 700
            ),
          ),
          textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
            titleLarge: GoogleFonts.outfit(
              textStyle: ThemeData.dark().textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
            ),
            headlineMedium: GoogleFonts.outfit(
              textStyle: ThemeData.dark().textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
            ),
          ),
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            backgroundColor: slateDark,
            selectedItemColor: primaryAmber,
            unselectedItemColor: Color(0xFF94A3B8), // Slate 400
          ),
        ),
        
        home: const NavigationContainer(),
      ),
    );
  }
}
