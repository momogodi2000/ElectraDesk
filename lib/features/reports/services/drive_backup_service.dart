import 'dart:io';

import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;

/// Service to upload daily report PDF to Google Drive
class DriveBackupService {
  DriveBackupService({GoogleSignIn? googleSignIn})
      : _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: [drive.DriveApi.driveFileScope],
            );

  final GoogleSignIn _googleSignIn;

  /// Whether user is currently signed in to Google
  Future<bool> get isSignedIn async => await _googleSignIn.isSignedIn();

  /// Sign in to Google (required before upload)
  Future<DriveResult> signIn() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) {
        return DriveResult(success: false, error: 'Connexion annulée');
      }
      return DriveResult(success: true);
    } catch (e, st) {
      return DriveResult(success: false, error: e.toString(), stackTrace: st);
    }
  }

  /// Sign out
  Future<void> signOut() => _googleSignIn.signOut();

  /// Upload file to Google Drive in folder "ElectraDesk/Rapports"
  Future<DriveResult> uploadReport({
    required File file,
    required String fileName,
  }) async {
    try {
      final client = await _googleSignIn.authenticatedClient();
      if (client == null) {
        return DriveResult(success: false, error: 'Non connecté à Google. Veuillez vous connecter dans Paramètres.');
      }

      final driveApi = drive.DriveApi(client);

      // Find or create ElectraDesk/Rapports folder
      final folderId = await _getOrCreateFolder(driveApi, 'ElectraDesk', null);
      final rapportsId = await _getOrCreateFolder(driveApi, 'Rapports', folderId);

      final driveFile = drive.File()
        ..name = fileName
        ..parents = [rapportsId];

      await driveApi.files.create(
        driveFile,
        uploadMedia: drive.Media(file.openRead(), file.lengthSync()),
      );

      return DriveResult(success: true);
    } catch (e, st) {
      return DriveResult(success: false, error: e.toString(), stackTrace: st);
    }
  }

  Future<String> _getOrCreateFolder(drive.DriveApi api, String name, String? parentId) async {
    final query = parentId != null
        ? "name='$name' and '$parentId' in parents and mimeType='application/vnd.google-apps.folder' and trashed=false"
        : "name='$name' and 'root' in parents and mimeType='application/vnd.google-apps.folder' and trashed=false";

    final list = await api.files.list(q: query, $fields: 'files(id,name)');
    if (list.files != null && list.files!.isNotEmpty) {
      return list.files!.first.id!;
    }

    final folder = drive.File()
      ..name = name
      ..mimeType = 'application/vnd.google-apps.folder';
    if (parentId != null) {
      folder.parents = [parentId];
    }
    final created = await api.files.create(folder);
    return created.id!;
  }
}

class DriveResult {
  DriveResult({required this.success, this.error, this.stackTrace});
  final bool success;
  final String? error;
  final StackTrace? stackTrace;
}
