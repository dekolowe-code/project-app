import 'dart:io' as io;
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:epub_view/epub_view.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dio/dio.dart';
import 'package:collection/collection.dart';
import 'package:xml/xml.dart';
import 'package:url_launcher/url_launcher.dart';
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

  double _fontSize = 18;
  Color _bgColor = const Color(0xFF0A1628);
  Color _textColor = const Color(0xFFE8E6E3);
  Color _surfaceColor = const Color(0xFF1A2A3A);
  String? _currentChapterTitle;
  bool _showSettings = false;

  static const _themes = [
    _ReaderTheme(name: 'Sombre', bg: Color(0xFF0A1628), text: Color(0xFFE8E6E3), surface: Color(0xFF1A2A3A)),
    _ReaderTheme(name: 'Sépia', bg: Color(0xFFF5EDD9), text: Color(0xFF3B2F1E), surface: Color(0xFFE8DCC8)),
    _ReaderTheme(name: 'Clair', bg: Color(0xFFFFFFFF), text: Color(0xFF1A1A1A), surface: Color(0xFFF5F5F5)),
  ];
  int _themeIndex = 0;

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
    setState(() {
      _error = null;
      _epubController?.dispose();
      _epubController = null;
    });

    if (widget.book.externalUrl != null && widget.book.externalUrl!.isNotEmpty) {
      setState(() => _localPath = 'external');
      return;
    }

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
        _initEpubController(Uint8List.fromList(response.data as List<int>));
      }

      setState(() {
        _localPath = downloadUrl;
        _isDownloading = false;
      });
    } catch (e) {
      setState(() {
        _isDownloading = false;
        _error = 'Erreur lors de la préparation: $e';
      });
    }
  }

  void _setupController(String path, String extension) {
    setState(() {
      _localPath = path;
      if (extension.toLowerCase() == 'epub') {
        try {
          final bytes = io.File(path).readAsBytesSync();
          _initEpubController(Uint8List.fromList(bytes));
        } catch (e) {
          _error = 'Erreur de lecture du fichier: $e';
        }
      }
    });
  }

  void _initEpubController(Uint8List bytes) {
    try {
      _epubController = EpubController(
        document: EpubDocument.openData(bytes),
      );

      _epubController!.currentValueListenable.addListener(_onChapterChanged);
    } catch (e) {
      if (e.toString().contains('cover')) {
        _error = 'Erreur de couverture du livre. Tentative de réparation...';
        _tryPatchEpubCover(bytes);
      } else {
        _error = 'Erreur: $e';
      }
    }
  }

  void _onChapterChanged() {
    final value = _epubController?.currentValue;
    if (value?.chapter?.Title != null && value!.chapter!.Title!.trim().isNotEmpty) {
      setState(() {
        _currentChapterTitle = value.chapter!.Title!.trim();
      });
    }
  }

  Future<void> _openExternalUrl() async {
    final url = widget.book.externalUrl;
    if (url == null || url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _tryPatchEpubCover(Uint8List bytes) async {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);

      for (final file in archive) {
        if (file.isFile && file.name.endsWith('.opf')) {
          final content = String.fromCharCodes(file.content);
          final doc = XmlDocument.parse(content);
          final meta = doc.findAllElements('meta').firstWhereOrNull(
            (e) => e.getAttribute('name')?.toLowerCase() == 'cover',
          );
          if (meta != null) {
            meta.remove();
            final patched = doc.toXmlString();
            final newArchive = Archive();
            for (final f in archive) {
              if (f.name == file.name) {
                newArchive.addFile(ArchiveFile(f.name, f.size, Uint8List.fromList(patched.codeUnits)));
              } else {
                newArchive.addFile(ArchiveFile(f.name, f.size, f.content as Uint8List));
              }
            }
            final encoded = ZipEncoder().encode(newArchive);
            if (encoded != null) {
              _epubController = EpubController(
                document: EpubDocument.openData(Uint8List.fromList(encoded)),
              );
              _epubController!.currentValueListenable.addListener(_onChapterChanged);
              return;
            }
          }
          break;
        }
      }
      setState(() => _error = 'Impossible de lire ce livre EPUB (fichier corrompu).');
    } catch (e) {
      setState(() => _error = 'Impossible de lire ce livre EPUB: $e');
    }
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

      if (downloadUrl.contains('/storage/v1/object/public/book-files/')) {
        final path = downloadUrl.split('/book-files/').last;
        downloadUrl = await Supabase.instance.client.storage
            .from('book-files')
            .createSignedUrl(path, 600);
      } else if (!downloadUrl.startsWith('http')) {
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

  void _onThemeChanged(int index) {
    setState(() {
      _themeIndex = index;
      _bgColor = _themes[index].bg;
      _textColor = _themes[index].text;
      _surfaceColor = _themes[index].surface;
    });
  }

  void _changeFontSize(double delta) {
    setState(() {
      _fontSize = (_fontSize + delta).clamp(12.0, 32.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = widget.book.isPremium;

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: Text(
          _currentChapterTitle ?? widget.book.title,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textColor),
        ),
        backgroundColor: _surfaceColor,
        elevation: 0,
        iconTheme: IconThemeData(color: _textColor),
        actions: [
          if (widget.book.externalUrl == null)
            IconButton(
              icon: Icon(_showSettings ? Icons.close : Icons.format_size),
              onPressed: () => setState(() => _showSettings = !_showSettings),
            ),
          if (_localPath != null && !isPremium && widget.book.externalUrl == null)
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () {},
            ),
        ],
      ),
      drawer: _epubController != null
          ? Drawer(
              backgroundColor: _surfaceColor,
              child: SafeArea(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: _surfaceColor,
                      child: Text(
                        'Table des matières',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _textColor,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: EpubViewTableOfContents(
                        controller: _epubController!,
                        padding: EdgeInsets.zero,
                        itemBuilder: (context, index, chapter, itemCount) {
                          final isSub = chapter.title!.startsWith('  ');
                          return ListTile(
                            dense: true,
                            title: Text(
                              chapter.title!.trim(),
                              style: TextStyle(
                                fontSize: isSub ? 14 : 15,
                                fontWeight: isSub ? FontWeight.normal : FontWeight.w600,
                                color: _textColor.withValues(alpha: isSub ? 0.75 : 1),
                              ),
                            ),
                            onTap: () {
                              _epubController!.scrollTo(index: chapter.startIndex);
                              Navigator.pop(context);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          if (_showSettings) _buildSettingsBar(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSettingsBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: _surfaceColor,
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.remove_circle_outline, color: _textColor, size: 20),
            onPressed: () => _changeFontSize(-2),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          Text(
            '${_fontSize.round()}',
            style: TextStyle(color: _textColor, fontSize: 14),
          ),
          IconButton(
            icon: Icon(Icons.add_circle_outline, color: _textColor, size: 20),
            onPressed: () => _changeFontSize(2),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          const SizedBox(width: 4),
          Container(height: 24, width: 1, color: _textColor.withValues(alpha: 0.2)),
          const SizedBox(width: 4),
          ...List.generate(_themes.length, (i) {
            final isActive = _themeIndex == i;
            return GestureDetector(
              onTap: () => _onThemeChanged(i),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _themes[i].bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isActive ? AppColors.gold : _textColor.withValues(alpha: 0.3),
                    width: isActive ? 2 : 1,
                  ),
                ),
                child: isActive
                    ? const Icon(Icons.check, color: AppColors.gold, size: 14)
                    : null,
              ),
            );
          }),
        ],
      ),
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
                  color: AppColors.gold.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.cloud_download, color: AppColors.gold, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                'Préparation de votre livre...',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textColor),
              ),
              const SizedBox(height: 12),
              Text(
                'Cela ne prendra que quelques instants.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _textColor.withValues(alpha: 0.7), fontSize: 14),
              ),
              const SizedBox(height: 32),
              LinearProgressIndicator(
                value: _downloadProgress,
                backgroundColor: _surfaceColor,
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
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: _textColor),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _checkAndPrepareFile,
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.gold),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
      );
    }

    if (_localPath == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (widget.book.externalUrl != null && widget.book.externalUrl!.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  color: AppColors.gold.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.link, color: AppColors.gold, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                widget.book.title,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: _textColor),
              ),
              const SizedBox(height: 12),
              Text(
                'Livre disponible en ligne',
                style: TextStyle(color: _textColor.withValues(alpha: 0.7), fontSize: 14),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _openExternalUrl,
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Lire en ligne'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: AppColors.bgBase,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final extension = widget.book.fileType ?? (widget.book.fileUrl?.split('.').last ?? 'pdf');

    if (extension.toLowerCase() == 'epub' && _epubController != null) {
      return Container(
        color: _bgColor,
        child: EpubView(
          controller: _epubController!,
          builders: EpubViewBuilders<DefaultBuilderOptions>(
            options: DefaultBuilderOptions(
              textStyle: TextStyle(
                height: 1.25,
                fontSize: _fontSize,
                color: _textColor,
              ),
              paragraphPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            errorBuilder: (context, error) {
              return Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Erreur de lecture: $error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _checkAndPrepareFile,
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              );
            },
            chapterDividerBuilder: (_) => Container(
              height: 32,
              alignment: Alignment.center,
              child: Container(
                height: 1,
                width: 60,
                color: _textColor.withValues(alpha: 0.2),
              ),
            ),
          ),
          onChapterChanged: (value) {
            if (value?.chapter?.Title != null && value!.chapter!.Title!.trim().isNotEmpty) {
              setState(() {
                _currentChapterTitle = value.chapter!.Title!.trim();
              });
            }
          },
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

class _ReaderTheme {
  final String name;
  final Color bg;
  final Color text;
  final Color surface;
  const _ReaderTheme({required this.name, required this.bg, required this.text, required this.surface});
}
