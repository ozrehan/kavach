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

/// Result returned to the app after a check (not stored as its own table).
abstract class RakshaResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RakshaResult._({
    required this.verdict,
    required this.spokenText,
    required this.easyLines,
    required this.reasons,
    required this.confidence,
    required this.detectedLanguage,
  });

  factory RakshaResult({
    required String verdict,
    required String spokenText,
    required String easyLines,
    required String reasons,
    required int confidence,
    required String detectedLanguage,
  }) = _RakshaResultImpl;

  factory RakshaResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return RakshaResult(
      verdict: jsonSerialization['verdict'] as String,
      spokenText: jsonSerialization['spokenText'] as String,
      easyLines: jsonSerialization['easyLines'] as String,
      reasons: jsonSerialization['reasons'] as String,
      confidence: jsonSerialization['confidence'] as int,
      detectedLanguage: jsonSerialization['detectedLanguage'] as String,
    );
  }

  String verdict;

  String spokenText;

  String easyLines;

  String reasons;

  int confidence;

  String detectedLanguage;

  /// Returns a shallow copy of this [RakshaResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RakshaResult copyWith({
    String? verdict,
    String? spokenText,
    String? easyLines,
    String? reasons,
    int? confidence,
    String? detectedLanguage,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RakshaResult',
      'verdict': verdict,
      'spokenText': spokenText,
      'easyLines': easyLines,
      'reasons': reasons,
      'confidence': confidence,
      'detectedLanguage': detectedLanguage,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RakshaResult',
      'verdict': verdict,
      'spokenText': spokenText,
      'easyLines': easyLines,
      'reasons': reasons,
      'confidence': confidence,
      'detectedLanguage': detectedLanguage,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RakshaResultImpl extends RakshaResult {
  _RakshaResultImpl({
    required String verdict,
    required String spokenText,
    required String easyLines,
    required String reasons,
    required int confidence,
    required String detectedLanguage,
  }) : super._(
         verdict: verdict,
         spokenText: spokenText,
         easyLines: easyLines,
         reasons: reasons,
         confidence: confidence,
         detectedLanguage: detectedLanguage,
       );

  /// Returns a shallow copy of this [RakshaResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RakshaResult copyWith({
    String? verdict,
    String? spokenText,
    String? easyLines,
    String? reasons,
    int? confidence,
    String? detectedLanguage,
  }) {
    return RakshaResult(
      verdict: verdict ?? this.verdict,
      spokenText: spokenText ?? this.spokenText,
      easyLines: easyLines ?? this.easyLines,
      reasons: reasons ?? this.reasons,
      confidence: confidence ?? this.confidence,
      detectedLanguage: detectedLanguage ?? this.detectedLanguage,
    );
  }
}
