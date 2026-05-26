import 'package:flutter/material.dart';
import '../../core/services/google_sheets_service.dart';
import '../../core/sync/automatic_sync_service.dart';
import '../../core/sync/sync_manager.dart';

/// Google Sheets Integration Widget
/// Provides UI for signing in and syncing data
class GoogleSheetsIntegration extends StatefulWidget {
  final String spreadsheetId;
  final VoidCallback? onSyncComplete;

  const GoogleSheetsIntegration({
    super.key,
    required this.spreadsheetId,
    this.onSyncComplete,
  });

  @override
  State<GoogleSheetsIntegration> createState() =>
      _GoogleSheetsIntegrationState();
}

class _GoogleSheetsIntegrationState extends State<GoogleSheetsIntegration> {
  late GoogleSheetsService _sheetsService;
  late SyncManager _syncManager;
  late AutomaticSyncService _automaticSyncService;

  bool _isSignedIn = false;
  bool _isSyncing = false;
  String _statusMessage = 'Not signed in';
  int _pendingSyncCount = 0;

  @override
  void initState() {
    super.initState();
    _sheetsService = GoogleSheetsService();
    _syncManager = SyncManager();
    _automaticSyncService = AutomaticSyncService();
    _checkSignInStatus();
    _updatePendingSyncCount();
  }

  Future<void> _checkSignInStatus() async {
    setState(() {
      _isSignedIn = _sheetsService.isSignedIn();
      _statusMessage = _isSignedIn
          ? 'Signed in as: ${_sheetsService.getUserEmail()}'
          : 'Not signed in';
    });
  }

  Future<void> _handleSignIn() async {
    setState(() => _statusMessage = 'Signing in...');

    final success = await _sheetsService.signIn();

    setState(() {
      _isSignedIn = success;
      _statusMessage = success
          ? 'Signed in as: ${_sheetsService.getUserEmail()}'
          : 'Sign in failed';
    });

    _updatePendingSyncCount();
  }

  Future<void> _handleSignOut() async {
    await _sheetsService.signOut();
    setState(() {
      _isSignedIn = false;
      _statusMessage = 'Signed out';
    });
  }

  Future<void> _handleSync() async {
    if (!_isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in first')),
      );
      return;
    }

    setState(() {
      _isSyncing = true;
      _statusMessage = 'Syncing...';
    });

    final hasInternet = await _syncManager.hasInternetConnection();

    if (!hasInternet) {
      setState(() {
        _isSyncing = false;
        _statusMessage = 'No internet connection';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No internet connection')),
        );
      }
      return;
    }

    final success = await _syncManager.syncLocalToSheets(widget.spreadsheetId);
    final errorMsg = _syncManager.getLastSyncError();

    setState(() {
      _isSyncing = false;
      _statusMessage =
          success ? _syncManager.getSyncStatus() : (errorMsg ?? 'Sync failed');
    });

    _updatePendingSyncCount();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? 'Sync completed successfully'
              : (errorMsg != null ? 'Sync failed: $errorMsg' : 'Sync failed')),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }

    widget.onSyncComplete?.call();
  }

  Future<void> _handleSyncFromSheets() async {
    if (!_isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in first')),
      );
      return;
    }

    setState(() {
      _isSyncing = true;
      _statusMessage = 'Pulling from Sheets...';
    });

    final hasInternet = await _syncManager.hasInternetConnection();

    if (!hasInternet) {
      setState(() {
        _isSyncing = false;
        _statusMessage = 'No internet connection';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No internet connection')),
        );
      }
      return;
    }

    final success = await _syncManager.syncSheetsToLocal(widget.spreadsheetId);
    final errorMsg = _syncManager.getLastSyncError();

    setState(() {
      _isSyncing = false;
      _statusMessage =
          success ? 'Pull from Sheets completed' : (errorMsg ?? 'Pull failed');
    });

    _updatePendingSyncCount();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? 'Data pulled successfully'
              : (errorMsg != null ? 'Pull failed: $errorMsg' : 'Pull failed')),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }

    widget.onSyncComplete?.call();
  }

  Future<void> _handleRefresh() async {
    if (!_isSignedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to refresh sync status')),
      );
      await _updatePendingSyncCount();
      return;
    }

    setState(() {
      _isSyncing = true;
      _statusMessage = 'Refreshing sync status...';
    });

    final hasInternet = await _syncManager.hasInternetConnection();
    if (hasInternet) {
      await _automaticSyncService.processPendingSyncs();
    }

    await _updatePendingSyncCount();

    setState(() {
      _isSyncing = false;
      _statusMessage = hasInternet
          ? _syncManager.getSyncStatus()
          : 'Offline: refresh completed';
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hasInternet
              ? 'Refresh completed'
              : 'Offline: pending count refreshed'),
          backgroundColor: hasInternet ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  Future<void> _updatePendingSyncCount() async {
    try {
      final count = await _automaticSyncService.getPendingSyncCount();
      if (mounted) {
        setState(() {
          _pendingSyncCount = count;
        });
      }
    } catch (e) {
      debugPrint('Failed to update pending sync count: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title
            const Text(
              'Google Sheets Sync',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Status Card
            Card(
              color: _isSignedIn ? Colors.green.shade50 : Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _isSignedIn ? Icons.check_circle : Icons.info,
                          color: _isSignedIn ? Colors.green : Colors.orange,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _statusMessage,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _syncManager.getSyncStatus(),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pending uploads: $_pendingSyncCount',
                      style: TextStyle(
                        fontSize: 12,
                        color: _pendingSyncCount > 0
                            ? Colors.red.shade700
                            : Colors.green.shade700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons
            if (!_isSignedIn)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _handleSignIn,
                  icon: const Icon(Icons.login),
                  label: const Text('Sign In with Google'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              )
            else
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSyncing ? null : _handleSync,
                      icon: _isSyncing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.cloud_upload),
                      label:
                          Text(_isSyncing ? 'Syncing...' : 'Upload to Sheets'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSyncing ? null : _handleSyncFromSheets,
                      icon: _isSyncing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.cloud_download),
                      label:
                          Text(_isSyncing ? 'Pulling...' : 'Pull from Sheets'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _handleRefresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Refresh Pending Syncs'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _handleSignOut,
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign Out'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 20),

            // Info Box
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                border: Border.all(color: Colors.blue.shade200),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'How it works:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '1. Sign in with your Google account\n'
                    '2. Click "Sync Now" to sync data\n'
                    '3. Data will be uploaded to Google Sheets\n'
                    '4. Works with or without internet',
                    style: TextStyle(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
