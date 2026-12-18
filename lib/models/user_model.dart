import '../core/utils/model_converters.dart';

// User profile data model for the Fall Detection application.
class UserModel {
  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.linkedDeviceId,
  });

  final String id;
  final String fullName;
  final String email;
  final String? linkedDeviceId;

  UserModel copyWith({
    String? id,
    String? fullName,
    String? email,
    String? linkedDeviceId,
    bool clearLinkedDeviceId = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      linkedDeviceId:
          clearLinkedDeviceId ? null : (linkedDeviceId ?? this.linkedDeviceId),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'fullName': fullName,
      'email': email,
      'linkedDeviceId': linkedDeviceId,
    };
  }

  factory UserModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return UserModel(
      id: ModelConverters.parseString(
        map['id'],
        fallback: documentId ?? '',
      ),
      fullName: ModelConverters.parseString(map['fullName']),
      email: ModelConverters.parseString(map['email']),
      linkedDeviceId: ModelConverters.parseNullableString(
        map['linkedDeviceId'],
      ),
    );
  }
}
