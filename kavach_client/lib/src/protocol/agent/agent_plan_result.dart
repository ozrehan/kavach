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

/// One next action returned by the agent planner (not a table).
/// params encodes: action|target|text|needsConfirm(0/1)
abstract class AgentPlanResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AgentPlanResult._({
    required this.action,
    required this.title,
    required this.steps,
    required this.safety,
    required this.spokenText,
    required this.params,
  });

  factory AgentPlanResult({
    required String action,
    required String title,
    required String steps,
    required String safety,
    required String spokenText,
    required String params,
  }) = _AgentPlanResultImpl;

  factory AgentPlanResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return AgentPlanResult(
      action: jsonSerialization['action'] as String,
      title: jsonSerialization['title'] as String,
      steps: jsonSerialization['steps'] as String,
      safety: jsonSerialization['safety'] as String,
      spokenText: jsonSerialization['spokenText'] as String,
      params: jsonSerialization['params'] as String,
    );
  }

  String action;

  String title;

  String steps;

  String safety;

  String spokenText;

  String params;

  /// Returns a shallow copy of this [AgentPlanResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AgentPlanResult copyWith({
    String? action,
    String? title,
    String? steps,
    String? safety,
    String? spokenText,
    String? params,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AgentPlanResult',
      'action': action,
      'title': title,
      'steps': steps,
      'safety': safety,
      'spokenText': spokenText,
      'params': params,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AgentPlanResult',
      'action': action,
      'title': title,
      'steps': steps,
      'safety': safety,
      'spokenText': spokenText,
      'params': params,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AgentPlanResultImpl extends AgentPlanResult {
  _AgentPlanResultImpl({
    required String action,
    required String title,
    required String steps,
    required String safety,
    required String spokenText,
    required String params,
  }) : super._(
         action: action,
         title: title,
         steps: steps,
         safety: safety,
         spokenText: spokenText,
         params: params,
       );

  /// Returns a shallow copy of this [AgentPlanResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AgentPlanResult copyWith({
    String? action,
    String? title,
    String? steps,
    String? safety,
    String? spokenText,
    String? params,
  }) {
    return AgentPlanResult(
      action: action ?? this.action,
      title: title ?? this.title,
      steps: steps ?? this.steps,
      safety: safety ?? this.safety,
      spokenText: spokenText ?? this.spokenText,
      params: params ?? this.params,
    );
  }
}
