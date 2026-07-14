// lib/providers/backup_provider.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';

class BackupProvider extends ChangeNotifier {
  bool _autoBackupEnabled = false;
  bool _isBackingUp = false;
  bool _isRestoring = false;
  String _lastBackupInfo = 'No backups yet';
  String? _lastBackupTime;
  String? _error;
  String _backupLocation = 'Backup not available on web';
  List<Map<String, dynamic>> _backupHistory = [];
  
  // ✅ New: Retention settings
  bool _keepForever = true;  // Default: keep all backups forever
  int _retentionDays = 365;   // If not keeping forever, keep for 1 year

  BackupProvider() {
    _init();
  }

  Future<void> _init() async {
    await _loadSettings();
    await _loadRetentionSettings(); // ✅ Load retention settings
    if (!kIsWeb) {
      await _setupBackupLocation();
      await _loadBackupHistory();
    }
  }

  // Getters
  bool get autoBackupEnabled => _autoBackupEnabled;
  bool get isBackingUp => _isBackingUp;
  bool get isRestoring => _isRestoring;
  String get lastBackupInfo => _lastBackupInfo;
  String? get lastBackupTime => _lastBackupTime;
  String? get error => _error;
  String get backupLocation => _backupLocation;
  List<Map<String, dynamic>> get backupHistory => _backupHistory;
  bool get keepForever => _keepForever;
  int get retentionDays => _retentionDays;

  // ✅ New: Load retention settings
  Future<void> _loadRetentionSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _keepForever = prefs.getBool('keep_backups_forever') ?? true;
    _retentionDays = prefs.getInt('backup_retention_days') ?? 365;
    notifyListeners();
  }

  // ✅ New: Set retention policy
  Future<void> setKeepForever(bool keepForever) async {
    _keepForever = keepForever;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('keep_backups_forever', keepForever);
    notifyListeners();
  }

  // ✅ New: Set retention days
  Future<void> setRetentionDays(int days) async {
    _retentionDays = days;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('backup_retention_days', days);
    notifyListeners();
  }

  String get nextBackupTime {
    if (!_autoBackupEnabled) return 'Disabled';
    final now = DateTime.now();
    var nextBackup = DateTime(now.year, now.month, now.day, 2);
    if (nextBackup.isBefore(now)) {
      nextBackup = nextBackup.add(const Duration(days: 1));
    }
    final hours = (nextBackup.difference(now).inHours).toString();
    return 'in $hours hours';
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _autoBackupEnabled = prefs.getBool('auto_backup') ?? false;
    _lastBackupTime = prefs.getString('last_backup_time');
    if (_lastBackupTime != null) {
      _lastBackupInfo = 'Last backup: ${_formatDate(DateTime.parse(_lastBackupTime!))}';
    }
    notifyListeners();
  }

  Future<void> _loadBackupHistory() async {
    if (kIsWeb) {
      _backupHistory = [];
      notifyListeners();
      return;
    }
    
    final backups = await getAvailableBackups();
    _backupHistory = backups;
    notifyListeners();
  }

  Future<void> _setupBackupLocation() async {
    if (kIsWeb) {
      _backupLocation = 'Backup not available on web';
      notifyListeners();
      return;
    }
    
    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/dervin_pharmacy_backups');
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }
      _backupLocation = backupDir.path;
    } catch (e) {
      _error = e.toString();
      _backupLocation = 'Error: ${e.toString()}';
    }
    notifyListeners();
  }

  Future<void> toggleAutoBackup(bool enabled) async {
    _autoBackupEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_backup', enabled);
    
    if (enabled && !kIsWeb) {
      await _scheduleAutoBackup();
    }
    
    notifyListeners();
  }

  Future<void> _scheduleAutoBackup() async {
    await _checkAndPerformScheduledBackup();
  }

  Future<void> checkAutoBackup() async {
    if (_autoBackupEnabled && !kIsWeb) {
      await _checkAndPerformScheduledBackup();
    }
  }

  Future<void> _checkAndPerformScheduledBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final lastBackup = prefs.getString('last_backup_time');
    
    if (lastBackup != null) {
      final lastBackupDate = DateTime.parse(lastBackup);
      final now = DateTime.now();
      
      if (now.difference(lastBackupDate).inHours >= 24) {
        await performBackup(auto: true);
      }
    } else {
      await performBackup(auto: true);
    }
  }

  // ✅ UPDATED: performBackup with retention
  Future<bool> performBackup({bool auto = false}) async {
    if (kIsWeb) {
      _error = 'Backup is not supported on web. Please use mobile or desktop version.';
      notifyListeners();
      return false;
    }
    
    _isBackingUp = true;
    _error = null;
    notifyListeners();

    try {
      final backupData = <String, dynamic>{};
      
      final timestamp = DateTime.now();
      backupData['_metadata'] = {
        'version': '1.0.0',
        'timestamp': timestamp.toIso8601String(),
        'app_name': 'Dervin Pharmacy',
        'auto_backup': auto,
      };
      
      final prefs = await SharedPreferences.getInstance();
      backupData['settings'] = {
        'auto_backup': prefs.getBool('auto_backup'),
        'language': prefs.getString('language'),
        'theme_mode': prefs.getString('theme_mode'),
        'keep_backups_forever': prefs.getBool('keep_backups_forever'),
        'backup_retention_days': prefs.getInt('backup_retention_days'),
      };
      
      final backupFileName = 'backup_${timestamp.year}_${timestamp.month}_${timestamp.day}_${timestamp.hour}_${timestamp.minute}.json';
      final backupFile = File('$_backupLocation/$backupFileName');
      await backupFile.writeAsString(jsonEncode(backupData));
      
      // ✅ NEW: Clean old backups based on retention settings
      if (_keepForever) {
        // Keep all backups forever - do nothing
        print('📁 Keeping all backups forever');
      } else {
        // Clean backups older than retention days
        await _cleanOldBackupsByAge(daysToKeep: _retentionDays);
      }
      
      _lastBackupTime = timestamp.toIso8601String();
      _lastBackupInfo = 'Last backup: ${_formatDate(timestamp)}';
      
      await prefs.setString('last_backup_time', _lastBackupTime!);
      await prefs.setString('last_backup_file', backupFileName);
      
      await _loadBackupHistory();
      
      _isBackingUp = false;
      notifyListeners();
      
      return true;
    } catch (e) {
      _error = e.toString();
      _isBackingUp = false;
      notifyListeners();
      return false;
    }
  }

  // ✅ NEW: Clean backups by age
  Future<void> _cleanOldBackupsByAge({int daysToKeep = 365}) async {
    if (kIsWeb) return;
    
    final backups = await getAvailableBackups();
    final now = DateTime.now();
    int deletedCount = 0;
    
    for (var backup in backups) {
      try {
        final backupDate = DateTime.parse(backup['timestamp']);
        final daysOld = now.difference(backupDate).inDays;
        
        if (daysOld > daysToKeep) {
          final file = File(backup['path']);
          if (await file.exists()) {
            await file.delete();
            deletedCount++;
          }
        }
      } catch (e) {
        // Skip if can't parse date
      }
    }
    
    if (deletedCount > 0) {
      print('🗑️ Deleted $deletedCount old backups');
    }
    
    await _loadBackupHistory();
    notifyListeners();
  }

  // ✅ KEPT but not used automatically (manual cleanup)
  Future<void> deleteOldBackups({int keepCount = 10}) async {
    if (kIsWeb) return;
    
    final backups = await getAvailableBackups();
    if (backups.length > keepCount) {
      for (int i = keepCount; i < backups.length; i++) {
        final file = File(backups[i]['path']);
        if (await file.exists()) {
          await file.delete();
        }
      }
      await _loadBackupHistory();
      notifyListeners();
    }
  }

  Future<bool> restoreBackup(String backupPath) async {
    if (kIsWeb) {
      _error = 'Restore is not supported on web. Please use mobile or desktop version.';
      notifyListeners();
      return false;
    }
    
    _isRestoring = true;
    _error = null;
    notifyListeners();

    try {
      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        throw Exception('Backup file not found');
      }
      
      final backupContent = await backupFile.readAsString();
      final backupData = jsonDecode(backupContent) as Map<String, dynamic>;
      
      if (backupData['settings'] != null) {
        final prefs = await SharedPreferences.getInstance();
        final settings = backupData['settings'] as Map<String, dynamic>;
        
        if (settings['auto_backup'] != null) {
          await prefs.setBool('auto_backup', settings['auto_backup'] as bool);
          _autoBackupEnabled = settings['auto_backup'] as bool;
        }
        if (settings['language'] != null) {
          await prefs.setString('language', settings['language'] as String);
        }
        if (settings['theme_mode'] != null) {
          await prefs.setString('theme_mode', settings['theme_mode'] as String);
        }
        if (settings['keep_backups_forever'] != null) {
          await prefs.setBool('keep_backups_forever', settings['keep_backups_forever'] as bool);
          _keepForever = settings['keep_backups_forever'] as bool;
        }
        if (settings['backup_retention_days'] != null) {
          await prefs.setInt('backup_retention_days', settings['backup_retention_days'] as int);
          _retentionDays = settings['backup_retention_days'] as int;
        }
      }
      
      _isRestoring = false;
      notifyListeners();
      
      return true;
    } catch (e) {
      _error = e.toString();
      _isRestoring = false;
      notifyListeners();
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getAvailableBackups() async {
    if (kIsWeb) {
      return [];
    }
    
    final backups = <Map<String, dynamic>>[];
    final backupDir = Directory(_backupLocation);
    
    try {
      if (await backupDir.exists()) {
        final files = await backupDir.list().toList();
        
        for (var file in files) {
          if (file is File && file.path.endsWith('.json')) {
            final fileName = file.path.split('/').last;
            final fileStat = await file.stat();
            
            try {
              final content = await file.readAsString();
              final data = jsonDecode(content);
              final metadata = data['_metadata'] ?? {};
              
              backups.add({
                'name': fileName,
                'path': file.path,
                'date': _formatDate(fileStat.modified),
                'size': _formatBytes(fileStat.size),
                'auto_backup': metadata['auto_backup'] ?? false,
                'timestamp': metadata['timestamp'] ?? fileStat.modified.toIso8601String(),
              });
            } catch (e) {
              backups.add({
                'name': fileName,
                'path': file.path,
                'date': _formatDate(fileStat.modified),
                'size': _formatBytes(fileStat.size),
                'auto_backup': false,
                'timestamp': fileStat.modified.toIso8601String(),
              });
            }
          }
        }
        
        backups.sort((a, b) => b['date'].compareTo(a['date']));
      }
    } catch (e) {
      _error = e.toString();
    }
    
    return backups;
  }

  Future<void> deleteBackup(String backupPath) async {
    if (kIsWeb) return;
    
    try {
      final file = File(backupPath);
      if (await file.exists()) {
        await file.delete();
        await _loadBackupHistory();
        notifyListeners();
      }
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // ❌ REMOVED: _cleanOldBackups() - replaced by age-based cleanup
  
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}