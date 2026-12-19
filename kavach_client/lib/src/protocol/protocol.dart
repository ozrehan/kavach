/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:kavach_client/src/protocol/raksha/family_alert.dart'
    as _i8j3kw93;
import 'package:kavach_client/src/protocol/raksha/reminder.dart' as _ijlmhrp7;
import 'package:kavach_client/src/protocol/raksha/scan_record.dart'
    as _ice87tzf;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'raksha/family_alert.dart' as _ith6zf6y;
import 'raksha/raksha_result.dart' as _io4pawow;
import 'raksha/reminder.dart' as _i6sdn4t9;
import 'raksha/scan_record.dart' as _iq6mamde;
export 'raksha/family_alert.dart';
export 'raksha/raksha_result.dart';
export 'raksha/reminder.dart';
export 'raksha/scan_record.dart';
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_ith6zf6y.FamilyAlert>,
          _isc.getType<_io4pawow.RakshaResult>,
          _isc.getType<_i6sdn4t9.Reminder>,
          _isc.getType<_iq6mamde.ScanRecord>,
          _isc.getType<_ith6zf6y.FamilyAlert?>,
          _isc.getType<_io4pawow.RakshaResult?>,
          _isc.getType<_i6sdn4t9.Reminder?>,
          _isc.getType<_iq6mamde.ScanRecord?>,
          _isc.getType<List<_ice87tzf.ScanRecord>>,
          _isc.getType<List<_i8j3kw93.FamilyAlert>>,
          _isc.getType<List<_ijlmhrp7.Reminder>>,
        ],
        modules: const [],
        classNames: const [
          'FamilyAlert',
          'RakshaResult',
          'Reminder',
          'ScanRecord',
        ],
      );

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _ith6zf6y.FamilyAlert) {
      return _ith6zf6y.FamilyAlert.fromJson(data) as T;
    }
    if (t == _io4pawow.RakshaResult) {
      return _io4pawow.RakshaResult.fromJson(data) as T;
    }
    if (t == _i6sdn4t9.Reminder) {
      return _i6sdn4t9.Reminder.fromJson(data) as T;
    }
    if (t == _iq6mamde.ScanRecord) {
      return _iq6mamde.ScanRecord.fromJson(data) as T;
    }
    if (t == _isc.getType<_ith6zf6y.FamilyAlert?>()) {
      return (data != null ? _ith6zf6y.FamilyAlert.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_io4pawow.RakshaResult?>()) {
      return (data != null ? _io4pawow.RakshaResult.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i6sdn4t9.Reminder?>()) {
      return (data != null ? _i6sdn4t9.Reminder.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iq6mamde.ScanRecord?>()) {
      return (data != null ? _iq6mamde.ScanRecord.fromJson(data) : null) as T;
    }
    if (t == List<_ice87tzf.ScanRecord>) {
      return (data as List)
              .map((e) => deserialize<_ice87tzf.ScanRecord>(e))
              .toList()
          as T;
    }
    if (t == List<_i8j3kw93.FamilyAlert>) {
      return (data as List)
              .map((e) => deserialize<_i8j3kw93.FamilyAlert>(e))
              .toList()
          as T;
    }
    if (t == List<_ijlmhrp7.Reminder>) {
      return (data as List)
              .map((e) => deserialize<_ijlmhrp7.Reminder>(e))
              .toList()
          as T;
    }
    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _ith6zf6y.FamilyAlert => 'FamilyAlert',
      _io4pawow.RakshaResult => 'RakshaResult',
      _i6sdn4t9.Reminder => 'Reminder',
      _iq6mamde.ScanRecord => 'ScanRecord',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('kavach.', '');
    }

    switch (data) {
      case _ith6zf6y.FamilyAlert():
        return 'FamilyAlert';
      case _io4pawow.RakshaResult():
        return 'RakshaResult';
      case _i6sdn4t9.Reminder():
        return 'Reminder';
      case _iq6mamde.ScanRecord():
        return 'ScanRecord';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'FamilyAlert') {
      return deserialize<_ith6zf6y.FamilyAlert>(data['data']);
    }
    if (dataClassName == 'RakshaResult') {
      return deserialize<_io4pawow.RakshaResult>(data['data']);
    }
    if (dataClassName == 'Reminder') {
      return deserialize<_i6sdn4t9.Reminder>(data['data']);
    }
    if (dataClassName == 'ScanRecord') {
      return deserialize<_iq6mamde.ScanRecord>(data['data']);
    }
    return super.deserializeByClassName(data);
  }

  @override
  String getModuleName() => 'kavach';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
