import '../core/utils/model_converters.dart';

// Emergency contact email recipient data model.
class ContactModel {
  const ContactModel({
    required this.id,
    required this.name,
    required this.email,
  });

  final String id;
  final String name;
  final String email;

  ContactModel copyWith({
    String? id,
    String? name,
    String? email,
  }) {
    return ContactModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'email': email,
    };
  }

  factory ContactModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    return ContactModel(
      id: ModelConverters.parseString(
        map['id'],
        fallback: documentId ?? '',
      ),
      name: ModelConverters.parseString(map['name']),
      email: ModelConverters.parseString(map['email']),
    );
  }
}
