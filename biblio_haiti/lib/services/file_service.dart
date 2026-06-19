import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FileService {
  final Dio _dio = Dio();

  Future<String> getLocalPath(String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$fileName';
  }

  Future<bool> isFileDownloaded(String fileName) async {
    final path = await getLocalPath(fileName);
    return File(path).exists();
  }

  Future<void> downloadFile({
    required String url,
    required String fileName,
    void Function(double)? onProgress,
  }) async {
    final path = await getLocalPath(fileName);
    
    try {
      await _dio.download(
        url,
        path,
        onReceiveProgress: (received, total) {
          if (total != -1 && onProgress != null) {
            onProgress(received / total);
          }
        },
      );
    } catch (e) {
      throw Exception('Erreur lors du téléchargement: $e');
    }
  }

  Future<void> deleteFile(String fileName) async {
    final path = await getLocalPath(fileName);
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}

final fileServiceProvider = Provider((ref) => FileService());
