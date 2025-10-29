import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/screens/auth_screen.dart';
import 'package:taskflow_front/screens/task_list_screen.dart';
import 'package:taskflow_front/utils/auth_manager.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import SharedPreferences
import 'package:flutter_localizations/flutter_localizations.dart'; // Import flutter_localizations

// The main entry point of the application.
// It's marked async to allow for asynchronous initialization tasks.
Future<void> main() async {
  print('main() started'); // Log: Application startup

  // Ensure that Flutter's widget bindings are initialized.
  // This is necessary before using certain Flutter features or plugins like SharedPreferences.
  WidgetsFlutterBinding.ensureInitialized();
  print('WidgetsFlutterBinding.ensureInitialized() called'); // Log: Bindings initialized

  // Initialise SharedPreferences. While getInstance() is called within AuthManager,
  // calling it here ensures it's ready early, which is particularly important for web.
  try {
    // We don't necessarily need to await here unless we need the instance immediately in main,
    // but calling it ensures it's initialized. AuthManager will call it again.
    // Keeping the await for demonstration as it was there.
    await SharedPreferences.getInstance();
    print('SharedPreferences.getInstance() called successfully in main'); // Log: SharedPreferences ready
  } catch (e) {
    print('Error calling SharedPreferences.getInstance() in main: $e'); // Log: Error during SharedPreferences init
    // In a production app, you might want more robust error handling here.
    // For now, we'll just print the error.
  }

  // Run the main application widget.
  runApp(const MyApp());
  print('runApp() called'); // Log: runApp completed
}

// The root widget of the application.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    print('MyApp build()'); // Log: MyApp building

    // ChangeNotifierProvider provides an instance of AuthManager to the widget tree.
    // This allows descendant widgets to access and listen to authentication state changes.
    return ChangeNotifierProvider(
      create: (context) {
        print('Creating AuthManager'); // Log: AuthManager instance created
        // AuthManager should load token from storage here or in its constructor/init method
        return AuthManager();
      },
      child: MaterialApp(
        title: 'TaskFlow',
        // --- ADDED LOCALIZATION DELEGATES AND SUPPORTED LOCALES ---
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en', ''), // English
          Locale('fr', ''), // French
          // Add other locales your app supports here
        ],
        // --- END ADDED LOCALIZATION ---

        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          // Customize the app's theme for a modern look and feel.
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
            elevation: 4,
            centerTitle: true, // Center app bar titles by default
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
          ),
          cardTheme: CardTheme(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0), // Add default card margin
          ),
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none, // Remove default border
            ),
            filled: true, // Add a filled background
            fillColor: Colors.blue.shade50, // Light blue fill color
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), // Adjust padding
            hintStyle: TextStyle(color: Colors.blueGrey.shade400), // Hint text color
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              elevation: 3,
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              foregroundColor: Colors.blueAccent, // Text button color
            ),
          ),
          colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.blue).copyWith(secondary: Colors.blueAccent), // Accent color
        ),
        debugShowCheckedModeBanner: false, // Hide the debug banner in the corner
        home: const AuthWrapper(), // Set AuthWrapper as the initial screen to handle authentication flow
      ),
    );
  }
}

// A StatefulWidget that handles the initial authentication check and navigates
// to the appropriate screen ONCE at startup.
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  _AuthWrapperState createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  // We no longer need a late variable and listener here, as navigation is handled
  // by the individual screens after user actions (login/logout).

  @override
  void initState() {
    super.initState();
    print('AuthWrapperState: initState()'); // Log: AuthWrapperState initialized

    // Use addPostFrameCallback to ensure context is fully built before accessing Provider
    // and starting the async check.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Get the AuthManager instance. listen: false is appropriate here.
      final authManager = Provider.of<AuthManager>(context, listen: false);

      // Perform the initial authentication status check.
      _checkAuthStatus(authManager);
    });
  }

  // Asynchronous function to check the authentication status by loading the token.
  // This function is called only ONCE during the initial startup.
  Future<void> _checkAuthStatus(AuthManager authManager) async {
    print('AuthWrapperState: _checkAuthStatus() started'); // Log: Auth status check started

    try {
      // Wait for the loadToken() future to complete. This reads the token from local storage.
      // Ensure loadToken handles the case where no token is found gracefully.
      await authManager.loadToken();
      print('AuthWrapperState: _checkAuthStatus() - loadToken() finished'); // Log: loadToken completed

      // Navigate based on the authentication status after the initial load.
      // AuthManager's isAuthenticated should be true if a valid token was loaded.
      _navigateToScreen(authManager.isAuthenticated);

    } catch (e) {
      print('AuthWrapperState: _checkAuthStatus() - Error during loadToken: $e'); // Log: Error during token loading
      // Handle potential errors during token loading (e.g., storage issues).
      // For simplicity, we'll just navigate to the auth screen on error.
      _navigateToScreen(false); // Navigate to AuthScreen on error
    }
  }

  // Function to navigate to the appropriate screen (TaskListScreen or AuthScreen).
  // This is primarily used for the initial navigation in AuthWrapper.
  void _navigateToScreen(bool isAuthenticated) {
    print('AuthWrapperState: _navigateToScreen() - isAuthenticated: $isAuthenticated'); // Log: Navigation decision

    // Check if the widget is still mounted before attempting navigation.
    if (!mounted) {
      print('AuthWrapperState: _navigateToScreen() - Widget not mounted, skipping navigation.'); // Log: Widget not mounted
      return;
    }

    // Use pushReplacement to replace the current screen with the destination screen.
    // This prevents the user from navigating back to the AuthWrapper loading screen.
    // Using rootNavigator: true ensures we replace the very first screen.
    if (isAuthenticated) {
      print('AuthWrapperState: Navigating to TaskListScreen'); // Log: Navigating to TaskListScreen
      Navigator.of(context, rootNavigator: true).pushReplacement(
        MaterialPageRoute(builder: (context) => const TaskListScreen()),
      );
    } else {
      print('AuthWrapperState: Navigating to AuthScreen'); // Log: Navigating to AuthScreen
      Navigator.of(context, rootNavigator: true).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthScreen()),
      );
    }
  }


  @override
  void dispose() {
    print('AuthWrapperState: dispose()'); // Log: AuthWrapperState disposing
    // No listener to remove here anymore.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // AuthWrapper's build method simply shows a loading indicator
    // while the initial authentication check is in progress.
    print('AuthWrapperState build() - Showing loading indicator'); // Log: Building loading state
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}