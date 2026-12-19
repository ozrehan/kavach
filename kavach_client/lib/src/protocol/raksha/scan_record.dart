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

/// One scan/check done by a user (voice, camera OCR, or typed text).
abstract class ScanRecord
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ScanRecord._({
    this.id,
    required this.userName,
    required this.mode,
    required this.inputType,
    required this.rawText,
    required this.summary,
    required this.verdict,
    required this.language,
    required this.createdAt,
  });

  factory ScanRecord({
    int? id,
    required String userName,
    required String mode,
    required String inputType,
    required String rawText,
    required String summary,
    required String verdict,
    required String language,
    required DateTime createdAt,
  }) = _ScanRecordImpl;

  factory ScanRecord.fromJson(Map<String, dynamic> jsonSerialization) {
    return ScanRecord(
      id: jsonSerialization['id'] as int?,
      userName: jsonSerialization['userName'] as String,
      mode: jsonSerialization['mode'] as String,
      inputType: jsonSerialization['inputType'] as String,
      rawText: jsonSerialization['rawText'] as String,
      summary: jsonSerialization['summary'] as String,
      verdict: jsonSerialization['verdict'] as String,
      language: jsonSerialization['language'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  String userName;

  String mode;

  String inputType;

  String rawText;

  String summary;

  String verdict;

  String language;

  DateTime createdAt;

  /// Returns a shallow copy of this [ScanRecord]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ScanRecord copyWith({
    int? id,
    String? userName,
    String? mode,
    String? inputType,
    String? rawText,
    String? summary,
    String? verdict,
    String? language,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ScanRecord',
      if (id != null) 'id': id,
      'userName': userName,
      'mode': mode,
      'inputType': inputType,
      'rawText': rawText,
      'summary': summary,
      'verdict': verdict,
      'language': language,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ScanRecord',
      if (id != null) 'id': id,
      'userName': userName,
      'mode': mode,
      'inputType': inputType,
      'rawText': rawText,
      'summary': summary,
      'verdict': verdict,
      'language': language,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ScanRecordImpl extends ScanRecord {
  _ScanRecordImpl({
    int? id,
    required String userName,
    required String mode,
    required String inputType,
    required String rawText,
    required String summary,
    required String verdict,
    required String language,
    required DateTime createdAt,
  }) : super._(
         id: id,
         userName: userName,
         mode: mode,
         inputType: inputType,
         rawText: rawText,
         summary: summary,
         verdict: verdict,
         language: language,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ScanRecord]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ScanRecord copyWith({
    Object? id = _Undefined,
    String? userName,
    String? mode,
    String? inputType,
    String? rawText,
    String? summary,
    String? verdict,
    String? language,
    DateTime? createdAt,
  }) {
    return ScanRecord(
      id: id is int? ? id : this.id,
      userName: userName ?? this.userName,
      mode: mode ?? this.mode,
      inputType: inputType ?? this.inputType,
      rawText: rawText ?? this.rawText,
      summary: summary ?? this.summary,
      verdict: verdict ?? this.verdict,
      language: language ?? this.language,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
