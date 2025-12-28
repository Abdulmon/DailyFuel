class OrganizationModel {
  final String id;
  final String name;
  final String description;
  final String email;
  final String? website;
  final String? phone;
  final String? address;
  final String? city;
  final String? state;
  final String? country;
  final String? postalCode;
  final String? profileImageUrl;
  final String? coverImageUrl;
  final List<String> categories; // Environmental, Health, Education, etc.
  final List<String> tags; // Specific focus areas
  final DateTime foundedDate;
  final int memberCount;
  final int eventCount;
  final int contentCount;
  final double rating;
  final int ratingCount;
  final bool isVerified;
  final bool isActive;
  final Map<String, dynamic> socialMedia; // Instagram, Facebook, Twitter, etc.
  final List<String> certifications; // Environmental certifications
  final Map<String, dynamic> analytics; // Organization performance metrics

  OrganizationModel({
    required this.id,
    required this.name,
    required this.description,
    required this.email,
    this.website,
    this.phone,
    this.address,
    this.city,
    this.state,
    this.country,
    this.postalCode,
    this.profileImageUrl,
    this.coverImageUrl,
    this.categories = const [],
    this.tags = const [],
    required this.foundedDate,
    this.memberCount = 0,
    this.eventCount = 0,
    this.contentCount = 0,
    this.rating = 0.0,
    this.ratingCount = 0,
    this.isVerified = false,
    this.isActive = true,
    this.socialMedia = const {},
    this.certifications = const [],
    this.analytics = const {},
  });

  factory OrganizationModel.fromMap(Map<String, dynamic> map) {
    return OrganizationModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      email: map['email'] ?? '',
      website: map['website'],
      phone: map['phone'],
      address: map['address'],
      city: map['city'],
      state: map['state'],
      country: map['country'],
      postalCode: map['postalCode'],
      profileImageUrl: map['profileImageUrl'],
      coverImageUrl: map['coverImageUrl'],
      categories: List<String>.from(map['categories'] ?? []),
      tags: List<String>.from(map['tags'] ?? []),
      foundedDate: map['foundedDate']?.toDate() ?? DateTime.now(),
      memberCount: map['memberCount'] ?? 0,
      eventCount: map['eventCount'] ?? 0,
      contentCount: map['contentCount'] ?? 0,
      rating: (map['rating'] ?? 0.0).toDouble(),
      ratingCount: map['ratingCount'] ?? 0,
      isVerified: map['isVerified'] ?? false,
      isActive: map['isActive'] ?? true,
      socialMedia: Map<String, dynamic>.from(map['socialMedia'] ?? {}),
      certifications: List<String>.from(map['certifications'] ?? []),
      analytics: Map<String, dynamic>.from(map['analytics'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'email': email,
      'website': website,
      'phone': phone,
      'address': address,
      'city': city,
      'state': state,
      'country': country,
      'postalCode': postalCode,
      'profileImageUrl': profileImageUrl,
      'coverImageUrl': coverImageUrl,
      'categories': categories,
      'tags': tags,
      'foundedDate': foundedDate,
      'memberCount': memberCount,
      'eventCount': eventCount,
      'contentCount': contentCount,
      'rating': rating,
      'ratingCount': ratingCount,
      'isVerified': isVerified,
      'isActive': isActive,
      'socialMedia': socialMedia,
      'certifications': certifications,
      'analytics': analytics,
    };
  }

  String get fullAddress {
    final parts = [address, city, state, country, postalCode]
        .where((part) => part != null && part.isNotEmpty)
        .toList();
    return parts.join(', ');
  }

  bool get hasLocation => city != null && city!.isNotEmpty;

  OrganizationModel copyWith({
    String? id,
    String? name,
    String? description,
    String? email,
    String? website,
    String? phone,
    String? address,
    String? city,
    String? state,
    String? country,
    String? postalCode,
    String? profileImageUrl,
    String? coverImageUrl,
    List<String>? categories,
    List<String>? tags,
    DateTime? foundedDate,
    int? memberCount,
    int? eventCount,
    int? contentCount,
    double? rating,
    int? ratingCount,
    bool? isVerified,
    bool? isActive,
    Map<String, dynamic>? socialMedia,
    List<String>? certifications,
    Map<String, dynamic>? analytics,
  }) {
    return OrganizationModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      email: email ?? this.email,
      website: website ?? this.website,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      postalCode: postalCode ?? this.postalCode,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      categories: categories ?? this.categories,
      tags: tags ?? this.tags,
      foundedDate: foundedDate ?? this.foundedDate,
      memberCount: memberCount ?? this.memberCount,
      eventCount: eventCount ?? this.eventCount,
      contentCount: contentCount ?? this.contentCount,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      isVerified: isVerified ?? this.isVerified,
      isActive: isActive ?? this.isActive,
      socialMedia: socialMedia ?? this.socialMedia,
      certifications: certifications ?? this.certifications,
      analytics: analytics ?? this.analytics,
    );
  }
}

class OrganizationContentModel {
  final String id;
  final String organizationId;
  final String organizationName;
  final String title;
  final String content;
  final String contentType; // 'tip', 'guide', 'article', 'video', 'infographic'
  final String category;
  final List<String> tags;
  final DateTime publishedAt;
  final bool isApproved;
  final bool isFeatured;
  final int views;
  final double rating;
  final int ratingCount;
  final String? imageUrl;
  final String? videoUrl;
  final Map<String, dynamic> metadata;

  OrganizationContentModel({
    required this.id,
    required this.organizationId,
    required this.organizationName,
    required this.title,
    required this.content,
    required this.contentType,
    required this.category,
    this.tags = const [],
    required this.publishedAt,
    this.isApproved = false,
    this.isFeatured = false,
    this.views = 0,
    this.rating = 0.0,
    this.ratingCount = 0,
    this.imageUrl,
    this.videoUrl,
    this.metadata = const {},
  });

  factory OrganizationContentModel.fromMap(Map<String, dynamic> map) {
    return OrganizationContentModel(
      id: map['id'] ?? '',
      organizationId: map['organizationId'] ?? '',
      organizationName: map['organizationName'] ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      contentType: map['contentType'] ?? 'tip',
      category: map['category'] ?? '',
      tags: List<String>.from(map['tags'] ?? []),
      publishedAt: map['publishedAt']?.toDate() ?? DateTime.now(),
      isApproved: map['isApproved'] ?? false,
      isFeatured: map['isFeatured'] ?? false,
      views: map['views'] ?? 0,
      rating: (map['rating'] ?? 0.0).toDouble(),
      ratingCount: map['ratingCount'] ?? 0,
      imageUrl: map['imageUrl'],
      videoUrl: map['videoUrl'],
      metadata: Map<String, dynamic>.from(map['metadata'] ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'organizationId': organizationId,
      'organizationName': organizationName,
      'title': title,
      'content': content,
      'contentType': contentType,
      'category': category,
      'tags': tags,
      'publishedAt': publishedAt,
      'isApproved': isApproved,
      'isFeatured': isFeatured,
      'views': views,
      'rating': rating,
      'ratingCount': ratingCount,
      'imageUrl': imageUrl,
      'videoUrl': videoUrl,
      'metadata': metadata,
    };
  }

  OrganizationContentModel copyWith({
    String? id,
    String? organizationId,
    String? organizationName,
    String? title,
    String? content,
    String? contentType,
    String? category,
    List<String>? tags,
    DateTime? publishedAt,
    bool? isApproved,
    bool? isFeatured,
    int? views,
    double? rating,
    int? ratingCount,
    String? imageUrl,
    String? videoUrl,
    Map<String, dynamic>? metadata,
  }) {
    return OrganizationContentModel(
      id: id ?? this.id,
      organizationId: organizationId ?? this.organizationId,
      organizationName: organizationName ?? this.organizationName,
      title: title ?? this.title,
      content: content ?? this.content,
      contentType: contentType ?? this.contentType,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      publishedAt: publishedAt ?? this.publishedAt,
      isApproved: isApproved ?? this.isApproved,
      isFeatured: isFeatured ?? this.isFeatured,
      views: views ?? this.views,
      rating: rating ?? this.rating,
      ratingCount: ratingCount ?? this.ratingCount,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      metadata: metadata ?? this.metadata,
    );
  }
}

class OrganizationAnalyticsModel {
  final String organizationId;
  final DateTime date;
  final int totalEvents;
  final int totalParticipants;
  final int totalContentViews;
  final int totalContentLikes;
  final double averageEventRating;
  final double averageContentRating;
  final Map<String, int> eventCategoryBreakdown;
  final Map<String, int> contentCategoryBreakdown;
  final List<Map<String, dynamic>> topPerformingEvents;
  final List<Map<String, dynamic>> topPerformingContent;

  OrganizationAnalyticsModel({
    required this.organizationId,
    required this.date,
    this.totalEvents = 0,
    this.totalParticipants = 0,
    this.totalContentViews = 0,
    this.totalContentLikes = 0,
    this.averageEventRating = 0.0,
    this.averageContentRating = 0.0,
    this.eventCategoryBreakdown = const {},
    this.contentCategoryBreakdown = const {},
    this.topPerformingEvents = const [],
    this.topPerformingContent = const [],
  });

  factory OrganizationAnalyticsModel.fromMap(Map<String, dynamic> map) {
    return OrganizationAnalyticsModel(
      organizationId: map['organizationId'] ?? '',
      date: map['date']?.toDate() ?? DateTime.now(),
      totalEvents: map['totalEvents'] ?? 0,
      totalParticipants: map['totalParticipants'] ?? 0,
      totalContentViews: map['totalContentViews'] ?? 0,
      totalContentLikes: map['totalContentLikes'] ?? 0,
      averageEventRating: (map['averageEventRating'] ?? 0.0).toDouble(),
      averageContentRating: (map['averageContentRating'] ?? 0.0).toDouble(),
      eventCategoryBreakdown: Map<String, int>.from(map['eventCategoryBreakdown'] ?? {}),
      contentCategoryBreakdown: Map<String, int>.from(map['contentCategoryBreakdown'] ?? {}),
      topPerformingEvents: List<Map<String, dynamic>>.from(map['topPerformingEvents'] ?? []),
      topPerformingContent: List<Map<String, dynamic>>.from(map['topPerformingContent'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'organizationId': organizationId,
      'date': date,
      'totalEvents': totalEvents,
      'totalParticipants': totalParticipants,
      'totalContentViews': totalContentViews,
      'totalContentLikes': totalContentLikes,
      'averageEventRating': averageEventRating,
      'averageContentRating': averageContentRating,
      'eventCategoryBreakdown': eventCategoryBreakdown,
      'contentCategoryBreakdown': contentCategoryBreakdown,
      'topPerformingEvents': topPerformingEvents,
      'topPerformingContent': topPerformingContent,
    };
  }

  OrganizationAnalyticsModel copyWith({
    String? organizationId,
    DateTime? date,
    int? totalEvents,
    int? totalParticipants,
    int? totalContentViews,
    int? totalContentLikes,
    double? averageEventRating,
    double? averageContentRating,
    Map<String, int>? eventCategoryBreakdown,
    Map<String, int>? contentCategoryBreakdown,
    List<Map<String, dynamic>>? topPerformingEvents,
    List<Map<String, dynamic>>? topPerformingContent,
  }) {
    return OrganizationAnalyticsModel(
      organizationId: organizationId ?? this.organizationId,
      date: date ?? this.date,
      totalEvents: totalEvents ?? this.totalEvents,
      totalParticipants: totalParticipants ?? this.totalParticipants,
      totalContentViews: totalContentViews ?? this.totalContentViews,
      totalContentLikes: totalContentLikes ?? this.totalContentLikes,
      averageEventRating: averageEventRating ?? this.averageEventRating,
      averageContentRating: averageContentRating ?? this.averageContentRating,
      eventCategoryBreakdown: eventCategoryBreakdown ?? this.eventCategoryBreakdown,
      contentCategoryBreakdown: contentCategoryBreakdown ?? this.contentCategoryBreakdown,
      topPerformingEvents: topPerformingEvents ?? this.topPerformingEvents,
      topPerformingContent: topPerformingContent ?? this.topPerformingContent,
    );
  }
} 