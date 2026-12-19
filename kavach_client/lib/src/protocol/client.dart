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
import 'dart:async' as _ida;
import 'dart:typed_data' as _idt;
import 'package:http/http.dart' as _i85jenna;
import 'package:kavach_client/src/protocol/agent/agent_plan_result.dart'
    as _itqz831s;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// Kavach agent brain + Gnani voice. The ONLY backend surface:
/// - [planAgentTask]: perceive -> plan ONE next action (Gemini when a
///   key is configured, Dart rules otherwise). The app executes,
///   verifies, and calls again until done / max 20 steps.
/// - [transcribe] / [speak]: Gnani STT/TTS, fail-soft (empty string)
///   so the app falls back to on-device speech.
///
/// Keys: app-supplied (Settings, secure device storage) first, then
/// server `passwords.yaml`. Keys are never logged or stored.
/// {@category Endpoint}
class EndpointAgent extends _isc.EndpointRef {
  EndpointAgent(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'agent';

  /// Plan the next phone-control action.
  /// [screenText] is the perceived accessibility elements, one per
  /// line. [historyText] is pipe-joined executed steps.
  _ida.Future<_itqz831s.AgentPlanResult> planAgentTask(
    String goal,
    String screenText,
    String historyText,
    String language, {
    String? appGeminiApiKey,
  }) => caller.callServerEndpoint<_itqz831s.AgentPlanResult>(
    'agent',
    'planAgentTask',
    {
      'goal': goal,
      'screenText': screenText,
      'historyText': historyText,
      'language': language,
      'appGeminiApiKey': appGeminiApiKey,
    },
  );

  /// Speech -> text via Gnani STT. Returns '' if no key / failure.
  _ida.Future<String> transcribe(
    _idt.ByteData audio,
    String languageCode, {
    String? appGnaniApiKey,
  }) => caller.callServerEndpoint<String>(
    'agent',
    'transcribe',
    {
      'audio': audio,
      'languageCode': languageCode,
      'appGnaniApiKey': appGnaniApiKey,
    },
  );

  /// Text -> speech via Gnani TTS. Base64 MP3, or '' on failure
  /// (app then speaks with offline device TTS).
  _ida.Future<String> speak(
    String text,
    String language, {
    String? appGnaniApiKey,
  }) => caller.callServerEndpoint<String>(
    'agent',
    'speak',
    {
      'text': text,
      'language': language,
      'appGnaniApiKey': appGnaniApiKey,
    },
  );
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointAgent agent = EndpointAgent(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {'agent': agent};

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {};
}
