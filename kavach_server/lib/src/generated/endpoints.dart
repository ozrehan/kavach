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
import 'dart:typed_data' as _idt;
import 'package:serverpod/serverpod.dart' as _is;
import '../agent/agent_endpoint.dart' as _i6aufbii;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'agent': _i6aufbii.AgentEndpoint()
        ..initialize(
          server,
          'agent',
          null,
        ),
    };
    connectors['agent'] = _is.EndpointConnector(
      name: 'agent',
      endpoint: endpoints['agent']!,
      methodConnectors: {
        'planAgentTask': _is.MethodConnector(
          name: 'planAgentTask',
          params: {
            'goal': _is.ParameterDescription(
              name: 'goal',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'screenText': _is.ParameterDescription(
              name: 'screenText',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'historyText': _is.ParameterDescription(
              name: 'historyText',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'appGeminiApiKey': _is.ParameterDescription(
              name: 'appGeminiApiKey',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agent'] as _i6aufbii.AgentEndpoint).planAgentTask(
                    session,
                    params['goal'],
                    params['screenText'],
                    params['historyText'],
                    params['language'],
                    appGeminiApiKey: params['appGeminiApiKey'],
                  ),
        ),
        'transcribe': _is.MethodConnector(
          name: 'transcribe',
          params: {
            'audio': _is.ParameterDescription(
              name: 'audio',
              type: _is.getType<_idt.ByteData>(),
              nullable: false,
            ),
            'languageCode': _is.ParameterDescription(
              name: 'languageCode',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'appGnaniApiKey': _is.ParameterDescription(
              name: 'appGnaniApiKey',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['agent'] as _i6aufbii.AgentEndpoint).transcribe(
                    session,
                    params['audio'],
                    params['languageCode'],
                    appGnaniApiKey: params['appGnaniApiKey'],
                  ),
        ),
        'speak': _is.MethodConnector(
          name: 'speak',
          params: {
            'text': _is.ParameterDescription(
              name: 'text',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'appGnaniApiKey': _is.ParameterDescription(
              name: 'appGnaniApiKey',
              type: _is.getType<String?>(),
              nullable: true,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['agent'] as _i6aufbii.AgentEndpoint).speak(
                session,
                params['text'],
                params['language'],
                appGnaniApiKey: params['appGnaniApiKey'],
              ),
        ),
      },
    );
  }
}
