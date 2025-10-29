import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Key to store the authentication token in SharedPreferences.
const String _tokenKey = 'authToken';
// Keys to store user ID and name (optional but recommended to avoid extra API calls).
const String _userIdKey = 'userId';
const String _userNameKey = 'userName';

// ChangeNotifier for managing the authentication state and notifying listeners.
class AuthManager with ChangeNotifier {
  String? _token; // The authentication token.
  String? _userId; // The ID of the authenticated user.
  String? _userName; // The name of the authenticated user.

  // Getters to access the authentication state and user information.
  String? get token => _token;
  String? get userId => _userId;
  String? get userName => _userName;
  bool get isAuthenticated => _token != null;

  bool get isInitialized => _token != null; // To check if user has logged in before

  // Loads the token and user information from local storage (SharedPreferences).
  Future<void> loadToken() async {
    print('AuthManager: loadToken() started'); // Log: Loading token started
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);
      _userId = prefs.getString(_userIdKey);
      _userName = prefs.getString(_userNameKey);

      // Notify listeners after loading the token and user data.
      notifyListeners();
      print('AuthManager: loadToken() - Loaded token and user data.');
    } catch (e) {
      print('AuthManager: loadToken() - Error during loading: $e');
      // In case of error, clear the stored values.
      _token = null;
      _userId = null;
      _userName = null;
      notifyListeners(); // Notify listeners after clearing data.
    }
    print('AuthManager: loadToken() finished');
  }

  // Saves the authentication token and user information to local storage.
  Future<void> saveAuthData(String token, String userId, String userName) async {
    print('AuthManager: saveAuthData() started'); // Log: Saving auth data started
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_userIdKey, userId);
      await prefs.setString(_userNameKey, userName);

      _token = token;
      _userId = userId;
      _userName = userName;
      notifyListeners(); // Notify listeners that the authentication state has changed.

      print('AuthManager: saveAuthData() - Data saved to SharedPreferences');
    } catch (e) {
      print('AuthManager: saveAuthData() - Error saving data: $e');
    }
    print('AuthManager: saveAuthData() finished');
  }

  // Removes the authentication token and user information from local storage.
  Future<void> logout() async {
    print('AuthManager: logout() started'); // Log: Logout started
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userIdKey);
      await prefs.remove(_userNameKey);

      _token = null;
      _userId = null;
      _userName = null;

      // Notify listeners after logout to update the UI.
      notifyListeners();
      print('AuthManager: logout() - Data removed from SharedPreferences');
    } catch (e) {
      print('AuthManager: logout() - Error during logout: $e');
    }
    print('AuthManager: logout() finished');
  }
}
