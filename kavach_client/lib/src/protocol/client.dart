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
import 'package:kavach_client/src/protocol/raksha/family_alert.dart'
    as _i8j3kw93;
import 'package:kavach_client/src/protocol/raksha/raksha_result.dart'
    as _ihhvt7b6;
import 'package:kavach_client/src/protocol/raksha/reminder.dart' as _ijlmhrp7;
import 'package:kavach_client/src/protocol/raksha/scan_record.dart'
    as _ice87tzf;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// Kavach brain + Gnani voice.
///
/// Safety first: scam check is rule-based on purpose — fast, explainable
/// to judges, and works even if every AI API is down. Gnani calls fail
/// soft (empty string) so the demo never crashes; the app then falls
/// back to offline text-to-speech / typed input.
/// {@category Endpoint}
class EndpointRaksha extends _isc.EndpointRef {
  EndpointRaksha(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'raksha';

  /// Speech -> text via Gnani STT. Returns '' if no key / any failure.
  /// [audio] is a short clip (wav/mp3/m4a, under 30s).
  /// [languageCode] is 'hi-IN' or 'te-IN'.
  _ida.Future<String> transcribe(
    _idt.ByteData audio,
    String languageCode,
  ) => caller.callServerEndpoint<String>(
    'raksha',
    'transcribe',
    {
      'audio': audio,
      'languageCode': languageCode,
    },
  );

  /// Text -> speech via Gnani TTS. Returns base64 MP3, or '' on failure
  /// (app then speaks offline with flutter_tts).
  _ida.Future<String> speak(
    String text,
    String language,
  ) => caller.callServerEndpoint<String>(
    'raksha',
    'speak',
    {
      'text': text,
      'language': language,
    },
  );

  /// The core check. [text] comes from voice, camera OCR, or typing.
  /// [mode] is blind / easy / elder. [inputType] is voice / camera / text.
  _ida.Future<_ihhvt7b6.RakshaResult> checkText(
    String text,
    String mode,
    String language,
    String inputType,
    String locationText,
  ) => caller.callServerEndpoint<_ihhvt7b6.RakshaResult>(
    'raksha',
    'checkText',
    {
      'text': text,
      'mode': mode,
      'language': language,
      'inputType': inputType,
      'locationText': locationText,
    },
  );

  _ida.Future<List<_ice87tzf.ScanRecord>> listHistory() =>
      caller.callServerEndpoint<List<_ice87tzf.ScanRecord>>(
        'raksha',
        'listHistory',
        {},
      );

  _ida.Future<List<_i8j3kw93.FamilyAlert>> listAlerts() =>
      caller.callServerEndpoint<List<_i8j3kw93.FamilyAlert>>(
        'raksha',
        'listAlerts',
        {},
      );

  _ida.Future<bool> markAlertSeen(int alertId) =>
      caller.callServerEndpoint<bool>(
        'raksha',
        'markAlertSeen',
        {'alertId': alertId},
      );

  /// Save a medicine reminder (name + time as spoken/typed, e.g.
  /// "Paracetamol", "subah 8 baje"). Stored in PostgreSQL via Serverpod.
  _ida.Future<_ijlmhrp7.Reminder> addReminder(
    String name,
    String timeText,
    String language,
  ) => caller.callServerEndpoint<_ijlmhrp7.Reminder>(
    'raksha',
    'addReminder',
    {
      'name': name,
      'timeText': timeText,
      'language': language,
    },
  );

  _ida.Future<List<_ijlmhrp7.Reminder>> listReminders() =>
      caller.callServerEndpoint<List<_ijlmhrp7.Reminder>>(
        'raksha',
        'listReminders',
        {},
      );

  _ida.Future<bool> deleteReminder(int reminderId) =>
      caller.callServerEndpoint<bool>(
        'raksha',
        'deleteReminder',
        {'reminderId': reminderId},
      );

  /// SOS: one huge button / voice command. Creates a family alert and
  /// fires the optional n8n webhook (WhatsApp/email automation).
  /// Returns a result the app speaks back as confirmation.
  _ida.Future<_ihhvt7b6.RakshaResult> sos(
    String mode,
    String language,
    String locationText,
  ) => caller.callServerEndpoint<_ihhvt7b6.RakshaResult>(
    'raksha',
    'sos',
    {
      'mode': mode,
      'language': language,
      'locationText': locationText,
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

  late final EndpointRaksha raksha = EndpointRaksha(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {'raksha': raksha};

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {};
}
