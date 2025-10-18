import 'package:cloud_firestore/cloud_firestore.dart';

class ReelModel {
  final String id;
  final String videoURL;
  final String title;
  final String description;
  final String uploadedBy;
  final DateTime createdAt;

  ReelModel({
    required this.id,
    required this.videoURL,
    required this.title,
    required this.description,
    required this.uploadedBy,
    required this.createdAt,
  });

  factory ReelModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ReelModel(
      id: doc.id,
      videoURL: data['videoURL'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      uploadedBy: data['uploadedBy'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'videoURL': videoURL,
      'title': title,
      'description': description,
      'uploadedBy': uploadedBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class BannerModel {
  final String id;
  final String imageURL;
  final String title;
  final String? link;
  final bool isActive;
  final DateTime createdAt;

  BannerModel({
    required this.id,
    required this.imageURL,
    required this.title,
    this.link,
    required this.isActive,
    required this.createdAt,
  });

  factory BannerModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return BannerModel(
      id: doc.id,
      imageURL: data['imageURL'] ?? '',
      title: data['title'] ?? '',
      link: data['link'],
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'imageURL': imageURL,
      'title': title,
      'link': link,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class NotificationModel {
  final String id;
  final String message;
  final List<String> targetUsers; // user IDs or 'all'
  final DateTime createdAt;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.message,
    required this.targetUsers,
    required this.createdAt,
    this.isRead = false,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      message: data['message'] ?? '',
      targetUsers: List<String>.from(data['targetUsers'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      isRead: data['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'message': message,
      'targetUsers': targetUsers,
      'createdAt': Timestamp.fromDate(createdAt),
      'isRead': isRead,
    };
  }
}
