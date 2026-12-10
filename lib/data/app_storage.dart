import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thin wrapper around FlutterSecureStorage for app persistence.
/// Values are stored as strings (JSON for complex types).
///
/// Falls back to in-memory storage if secure storage is unavailable or throws
/// (e.g. missing platform keychain entitlements in some environments).
class AppStorage {
  AppStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
              mOptions: MacOsOptions(accessibility: KeychainAccessibility.first_unlock),
            ),
        _memory = <String, String>{},
        _useMemoryOnly = false;

  /// In-memory store for tests / environments without secure storage.
  AppStorage.memory([Map<String, String>? initial])
      : _storage = null,
        _memory = {...?initial},
        _useMemoryOnly = true;

  final FlutterSecureStorage? _storage;
  final Map<String, String> _memory;
  bool _useMemoryOnly;

  Future<String?> read(String key) async {
    if (_useMemoryOnly) return _memory[key];
    try {
      final value = await _storage!.read(key: key);
      if (value != null) _memory[key] = value;
      return value;
    } catch (e) {
      debugPrint('AppStorage.read fallback for $key: $e');
      _useMemoryOnly = true;
      return _memory[key];
    }
  }

  Future<void> write(String key, String value) async {
    _memory[key] = value;
    if (_useMemoryOnly) return;
    try {
      await _storage!.write(key: key, value: value);
    } catch (e) {
      debugPrint('AppStorage.write fallback for $key: $e');
      _useMemoryOnly = true;
    }
  }

  Future<void> delete(String key) async {
    _memory.remove(key);
    if (_useMemoryOnly) return;
    try {
      await _storage!.delete(key: key);
    } catch (e) {
      debugPrint('AppStorage.delete fallback for $key: $e');
      _useMemoryOnly = true;
    }
  }
}
