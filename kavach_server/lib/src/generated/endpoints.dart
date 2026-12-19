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
import '../raksha/raksha_endpoint.dart' as _i61ouydi;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'raksha': _i61ouydi.RakshaEndpoint()
        ..initialize(
          server,
          'raksha',
          null,
        ),
    };
    connectors['raksha'] = _is.EndpointConnector(
      name: 'raksha',
      endpoint: endpoints['raksha']!,
      methodConnectors: {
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
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['raksha'] as _i61ouydi.RakshaEndpoint).transcribe(
                    session,
                    params['audio'],
                    params['languageCode'],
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
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['raksha'] as _i61ouydi.RakshaEndpoint).speak(
                    session,
                    params['text'],
                    params['language'],
                  ),
        ),
        'checkText': _is.MethodConnector(
          name: 'checkText',
          params: {
            'text': _is.ParameterDescription(
              name: 'text',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'mode': _is.ParameterDescription(
              name: 'mode',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'inputType': _is.ParameterDescription(
              name: 'inputType',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'locationText': _is.ParameterDescription(
              name: 'locationText',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['raksha'] as _i61ouydi.RakshaEndpoint).checkText(
                    session,
                    params['text'],
                    params['mode'],
                    params['language'],
                    params['inputType'],
                    params['locationText'],
                  ),
        ),
        'listHistory': _is.MethodConnector(
          name: 'listHistory',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['raksha'] as _i61ouydi.RakshaEndpoint)
                  .listHistory(session),
        ),
        'listAlerts': _is.MethodConnector(
          name: 'listAlerts',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['raksha'] as _i61ouydi.RakshaEndpoint)
                  .listAlerts(session),
        ),
        'markAlertSeen': _is.MethodConnector(
          name: 'markAlertSeen',
          params: {
            'alertId': _is.ParameterDescription(
              name: 'alertId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['raksha'] as _i61ouydi.RakshaEndpoint)
                  .markAlertSeen(
                    session,
                    params['alertId'],
                  ),
        ),
        'addReminder': _is.MethodConnector(
          name: 'addReminder',
          params: {
            'name': _is.ParameterDescription(
              name: 'name',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'timeText': _is.ParameterDescription(
              name: 'timeText',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['raksha'] as _i61ouydi.RakshaEndpoint).addReminder(
                    session,
                    params['name'],
                    params['timeText'],
                    params['language'],
                  ),
        ),
        'listReminders': _is.MethodConnector(
          name: 'listReminders',
          params: {},
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['raksha'] as _i61ouydi.RakshaEndpoint)
                  .listReminders(session),
        ),
        'deleteReminder': _is.MethodConnector(
          name: 'deleteReminder',
          params: {
            'reminderId': _is.ParameterDescription(
              name: 'reminderId',
              type: _is.getType<int>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['raksha'] as _i61ouydi.RakshaEndpoint)
                  .deleteReminder(
                    session,
                    params['reminderId'],
                  ),
        ),
        'sos': _is.MethodConnector(
          name: 'sos',
          params: {
            'mode': _is.ParameterDescription(
              name: 'mode',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'language': _is.ParameterDescription(
              name: 'language',
              type: _is.getType<String>(),
              nullable: false,
            ),
            'locationText': _is.ParameterDescription(
              name: 'locationText',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['raksha'] as _i61ouydi.RakshaEndpoint).sos(
                session,
                params['mode'],
                params['language'],
                params['locationText'],
              ),
        ),
      },
    );
  }
}
