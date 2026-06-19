import 'dart:io' as io;
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:epub_view/epub_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dio/dio.dart';
import '../../models/book_model.dart';
import '../../services/file_service.dart';
import '../../core/theme.dart';

class BookReaderScreen extends ConsumerStatefulWidget {
  final Book book;

  const BookReaderScreen({super.key, required this.book});

  @override
  ConsumerState<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends ConsumerState<BookReaderScreen> {
  bool _isDownloading = false;
  double _downloadProgress = 0;
  String? _localPath;
  String? _error;
  EpubController? _epubController;

  @override
  void initState() {
    super.initState();
    _checkAndPrepareFile();
  }

  @override
  void dispose() {
    _epubController?.dispose();
    super.dispose();
  }

  Future<void> _checkAndPrepareFile() async {
    final extension = widget.book.fileType ?? (widget.book.fileUrl?.split('.').last ?? 'pdf');
    final fileName = '${widget.book.id}.$extension';

    if (kIsWeb) {
      await _prepareWebReader(extension);
      return;
    }

    final fileService = ref.read(fileServiceProvider);
    final exists = await fileService.isFileDownloaded(fileName);
    if (exists) {
      final path = await fileService.getLocalPath(fileName);
      _setupController(path, extension);
    } else {
      _downloadFile(fileName);
    }
  }

  Future<void> _prepareWebReader(String extension) async {
    setState(() => _isDownloading = true);
    try {
      String downloadUrl = widget.book.fileUrl!;
      if (downloadUrl.contains('/storage/v1/object/public/book-files/')) {
        final path = downloadUrl.split('/book-files/').last;
        downloadUrl = await Supabase.instance.client.storage
            .from('book-files')
            .createSignedUrl(path, 3600);
      }

      if (extension.toLowerCase() == 'epub') {
        final dio = Dio();
        final response = await dio.get(
          downloadUrl,
          options: Options(responseType: ResponseType.bytes),
        );
        _epubController = EpubController(
          document: EpubDocument.openData(Uint8List.fromList(response.data as List<int>)),
        );
      }
      
      setState(() {
        _localPath = downloadUrl;
        _isDownloading = false;
      });
    } catch (e) {
      setState(() {
        _isDownloading = false;
        _error = 'Erreur lors de la préparation web: $e';
      });
    }
  }

  void _setupController(String path, String extension) {
    setState(() {
      _localPath = path;
      if (extension.toLowerCase() == 'epub') {
        _epubController = EpubController(
          document: EpubDocument.openData(io.File(path).readAsBytesSync()),
        );
      }
    });
  }

  Future<void> _downloadFile(String fileName) async {
    if (widget.book.fileUrl == null || widget.book.fileUrl!.isEmpty) {
      setState(() => _error = 'URL du fichier manquante');
      return;
    }

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
    });

    try {
      String downloadUrl = widget.book.fileUrl!;
      
      // Si l'URL provient de Supabase Storage, on génère un Signed URL
      if (downloadUrl.contains('/storage/v1/object/public/book-files/')) {
        final path = downloadUrl.split('/book-files/').last;
        downloadUrl = await Supabase.instance.client.storage
            .from('book-files')
            .createSignedUrl(path, 600); // Valide 10 minutes
      } else if (!downloadUrl.startsWith('http')) {
        // Cas où seul le chemin est stocké
        downloadUrl = await Supabase.instance.client.storage
            .from('book-files')
            .createSignedUrl(downloadUrl, 600);
      }

      final fileService = ref.read(fileServiceProvider);
      await fileService.downloadFile(
        url: downloadUrl,
        fileName: fileName,
        onProgress: (progress) {
          setState(() => _downloadProgress = progress);
        },
      );

      final path = await fileService.getLocalPath(fileName);
      final extension = widget.book.fileType ?? (widget.book.fileUrl?.split('.').last ?? 'pdf');
      
      setState(() => _isDownloading = false);
      _setupController(path, extension);
    } catch (e) {
      setState(() {
        _isDownloading = false;
        _error = 'Erreur lors du téléchargement: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = widget.book.isPremium;

    return Scaffold(
      backgroundColor: AppColors.bgBase,
      appBar: AppBar(
        title: Text(
          widget.book.title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.bgSurface,
        elevation: 0,
        actions: [
          if (_localPath != null && !isPremium)
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () {
                // Show info about the book
              },
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isDownloading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.cloud_download, color: AppColors.gold, size: 40),
              ),
              const SizedBox(height: 24),
              const Text(
                'Préparation de votre livre...',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                'Cela ne prendra que quelques instants pour une lecture hors ligne optimale.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 32),
              LinearProgressIndicator(
                value: _downloadProgress,
                backgroundColor: AppColors.bgSurface,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                borderRadius: BorderRadius.circular(10),
                minHeight: 8,
              ),
              const SizedBox(height: 12),
              Text('${(_downloadProgress * 100).toInt()}%'),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 60),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _checkAndPrepareFile,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (_localPath == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.gold));
    }

    final extension = widget.book.fileType ?? (widget.book.fileUrl?.split('.').last ?? 'pdf');

    if (extension.toLowerCase() == 'epub' && _epubController != null) {
      return EpubView(
        controller: _epubController!,
        builders: EpubViewBuilders<DefaultBuilderOptions>(
          options: const DefaultBuilderOptions(),
          chapterDividerBuilder: (_) => const Divider(),
        ),
      );
    }

    if (kIsWeb) {
      return SfPdfViewer.network(
        _localPath!,
        enableTextSelection: !widget.book.isPremium,
        onDocumentLoadFailed: (details) {
          setState(() => _error = 'Impossible de charger le PDF: ${details.description}');
        },
      );
    }

    return SfPdfViewer.file(
      io.File(_localPath!),
      enableTextSelection: !widget.book.isPremium,
      onDocumentLoadFailed: (details) {
        setState(() => _error = 'Impossible de charger le PDF: ${details.description}');
      },
    );
  }
}
