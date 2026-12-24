import 'package:cinemuse_app/features/notifications/domain/push_topic.dart';

/// What the server was last told about this device, kept on the device.
class PushRegistration {
  final String userId;

  /// The device's address at Firebase.
  final String token;
  final String language;
  final Set<PushTopic> topics;

  const PushRegistration({
    required this.userId,
    required this.token,
    required this.language,
    required this.topics,
  });

  factory PushRegistration.fromJson(Map<String, dynamic> json) =>
      PushRegistration(
        userId: json['user_id'] as String,
        token: json['token'] as String,
        language: json['language'] as String,
        topics: {
          for (final topic in PushTopic.values)
            if ((json['topics'] as List).contains(topic.name)) topic,
        },
      );

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'token': token,
    'language': language,
    'topics': [for (final topic in topics) topic.name],
  };
}
