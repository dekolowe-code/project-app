class Book {
  final String id;
  final String title;
  final String author;
  final String description;
  final String coverUrl;
  final String categoryId;
  final String categoryName;
  final int totalPages;
  final int readPages;
  final double rating;
  final int reviewCount;
  final bool isPremium;
  final bool isFree;
  final int? starCost;
  final List<String> tags;
  final String? language;
  final String? fileType;
  final String? fileUrl;
  final String? externalUrl;
  final bool isRecommended;
  final DateTime? publishedDate;
  final DateTime? addedDate;

  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.coverUrl,
    required this.categoryId,
    required this.categoryName,
    required this.totalPages,
    this.readPages = 0,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isPremium = false,
    this.isFree = true,
    this.starCost,
    this.tags = const [],
    this.language,
    this.fileType,
    this.fileUrl,
    this.externalUrl,
    this.isRecommended = false,
    this.publishedDate,
    this.addedDate,
  });

  double get progressPercentage => totalPages > 0 ? readPages / totalPages : 0.0;
  bool get isCompleted => readPages >= totalPages;
  bool get isStarted => readPages > 0;

  Book copyWith({
    String? id,
    String? title,
    String? author,
    String? description,
    String? coverUrl,
    String? categoryId,
    String? categoryName,
    int? totalPages,
    int? readPages,
    double? rating,
    int? reviewCount,
    bool? isPremium,
    bool? isFree,
    int? starCost,
    List<String>? tags,
    String? language,
    String? fileType,
    String? fileUrl,
    String? externalUrl,
    bool? isRecommended,
    DateTime? publishedDate,
    DateTime? addedDate,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      description: description ?? this.description,
      coverUrl: coverUrl ?? this.coverUrl,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      totalPages: totalPages ?? this.totalPages,
      readPages: readPages ?? this.readPages,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isPremium: isPremium ?? this.isPremium,
      isFree: isFree ?? this.isFree,
      starCost: starCost ?? this.starCost,
      tags: tags ?? this.tags,
      language: language ?? this.language,
      fileType: fileType ?? this.fileType,
      fileUrl: fileUrl ?? this.fileUrl,
      externalUrl: externalUrl ?? this.externalUrl,
      isRecommended: isRecommended ?? this.isRecommended,
      publishedDate: publishedDate ?? this.publishedDate,
      addedDate: addedDate ?? this.addedDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'description': description,
      'cover_url': coverUrl,
      'category_id': categoryId,
      'category_name': categoryName,
      'total_pages': totalPages,
      'read_pages': readPages,
      'rating': rating,
      'review_count': reviewCount,
      'is_premium': isPremium,
      'is_free': isFree,
      'star_cost': starCost,
      'tags': tags,
      'language': language,
      'file_type': fileType,
      'file_url': fileUrl,
      'external_url': externalUrl,
      'is_recommended': isRecommended,
      'published_date': publishedDate?.toIso8601String(),
      'added_date': addedDate?.toIso8601String(),
    };
  }

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      author: (json['author'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      coverUrl: (json['cover_url'] as String?) ?? '',
      categoryId: (json['category_id'] as String?) ?? '',
      categoryName: (json['category_name'] as String?) ?? '',
      totalPages: (json['total_pages'] as int?) ?? 0,
      readPages: json['read_pages'] as int? ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: json['review_count'] as int? ?? 0,
      isPremium: json['is_premium'] as bool? ?? false,
      isFree: json['is_free'] as bool? ?? true,
      starCost: json['star_cost'] as int?,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
      language: json['language'] as String?,
      fileType: json['file_type'] as String?,
      fileUrl: json['file_url'] as String?,
      externalUrl: json['external_url'] as String?,
      isRecommended: json['is_recommended'] as bool? ?? false,
      publishedDate: json['published_date'] != null
          ? DateTime.tryParse(json['published_date'] as String)
          : null,
      addedDate: json['added_date'] != null
          ? DateTime.tryParse(json['added_date'] as String)
          : null,
    );
  }
}

class BookChapter {
  final String id;
  final String bookId;
  final String title;
  final int chapterNumber;
  final int pageStart;
  final int pageEnd;
  final String content;

  BookChapter({
    required this.id,
    required this.bookId,
    required this.title,
    required this.chapterNumber,
    required this.pageStart,
    required this.pageEnd,
    required this.content,
  });

  factory BookChapter.fromJson(Map<String, dynamic> json) {
    return BookChapter(
      id: json['id'] as String,
      bookId: json['book_id'] as String,
      title: json['title'] as String,
      chapterNumber: json['chapter_number'] as int,
      pageStart: json['page_start'] as int,
      pageEnd: json['page_end'] as int,
      content: json['content'] as String,
    );
  }
}
