/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// Alert shown to family when a check is RISKY or FRAUD.
abstract class FamilyAlert
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FamilyAlert._({
    this.id,
    required this.message,
    required this.verdict,
    required this.seen,
    this.locationText,
    required this.createdAt,
  });

  factory FamilyAlert({
    int? id,
    required String message,
    required String verdict,
    required bool seen,
    String? locationText,
    required DateTime createdAt,
  }) = _FamilyAlertImpl;

  factory FamilyAlert.fromJson(Map<String, dynamic> jsonSerialization) {
    return FamilyAlert(
      id: jsonSerialization['id'] as int?,
      message: jsonSerialization['message'] as String,
      verdict: jsonSerialization['verdict'] as String,
      seen: _isc.BoolJsonExtension.fromJson(jsonSerialization['seen']),
      locationText: jsonSerialization['locationText'] as String?,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  String message;

  String verdict;

  bool seen;

  String? locationText;

  DateTime createdAt;

  /// Returns a shallow copy of this [FamilyAlert]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FamilyAlert copyWith({
    int? id,
    String? message,
    String? verdict,
    bool? seen,
    String? locationText,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FamilyAlert',
      if (id != null) 'id': id,
      'message': message,
      'verdict': verdict,
      'seen': seen,
      if (locationText != null) 'locationText': locationText,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FamilyAlert',
      if (id != null) 'id': id,
      'message': message,
      'verdict': verdict,
      'seen': seen,
      if (locationText != null) 'locationText': locationText,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FamilyAlertImpl extends FamilyAlert {
  _FamilyAlertImpl({
    int? id,
    required String message,
    required String verdict,
    required bool seen,
    String? locationText,
    required DateTime createdAt,
  }) : super._(
         id: id,
         message: message,
         verdict: verdict,
         seen: seen,
         locationText: locationText,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [FamilyAlert]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FamilyAlert copyWith({
    Object? id = _Undefined,
    String? message,
    String? verdict,
    bool? seen,
    Object? locationText = _Undefined,
    DateTime? createdAt,
  }) {
    return FamilyAlert(
      id: id is int? ? id : this.id,
      message: message ?? this.message,
      verdict: verdict ?? this.verdict,
      seen: seen ?? this.seen,
      locationText: locationText is String? ? locationText : this.locationText,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
