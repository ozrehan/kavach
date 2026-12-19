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
import 'package:kavach_server/src/generated/raksha/family_alert.dart'
    as _ii8o3yrb;
import 'package:kavach_server/src/generated/raksha/reminder.dart' as _i9vh9ykc;
import 'package:kavach_server/src/generated/raksha/scan_record.dart'
    as _i52dfp3m;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'raksha/family_alert.dart' as _ith6zf6y;
import 'raksha/raksha_result.dart' as _io4pawow;
import 'raksha/reminder.dart' as _i6sdn4t9;
import 'raksha/scan_record.dart' as _iq6mamde;
export 'raksha/family_alert.dart';
export 'raksha/raksha_result.dart';
export 'raksha/reminder.dart';
export 'raksha/scan_record.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_ith6zf6y.FamilyAlert>,
          _is.getType<_io4pawow.RakshaResult>,
          _is.getType<_i6sdn4t9.Reminder>,
          _is.getType<_iq6mamde.ScanRecord>,
          _is.getType<_ith6zf6y.FamilyAlert?>,
          _is.getType<_io4pawow.RakshaResult?>,
          _is.getType<_i6sdn4t9.Reminder?>,
          _is.getType<_iq6mamde.ScanRecord?>,
          _is.getType<List<_i52dfp3m.ScanRecord>>,
          _is.getType<List<_ii8o3yrb.FamilyAlert>>,
          _is.getType<List<_i9vh9ykc.Reminder>>,
        ],
        modules: const [_isp.Protocol.new],
        classNames: const [
          'FamilyAlert',
          'RakshaResult',
          'Reminder',
          'ScanRecord',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'family_alert',
      dartName: 'FamilyAlert',
      schema: 'public',
      module: 'kavach',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'message',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'verdict',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'seen',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
        ),
        _isp.ColumnDefinition(
          name: 'locationText',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'reminder',
      dartName: 'Reminder',
      schema: 'public',
      module: 'kavach',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'name',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'timeText',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'language',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'scan_record',
      dartName: 'ScanRecord',
      schema: 'public',
      module: 'kavach',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'userName',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'mode',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'inputType',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'rawText',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'summary',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'verdict',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'language',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
        ),
      ],
      foreignKeys: [],
      indexes: [],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _is.getType<_ith6zf6y.FamilyAlert?>()) {
      return (data != null ? _ith6zf6y.FamilyAlert.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_io4pawow.RakshaResult?>()) {
      return (data != null ? _io4pawow.RakshaResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i6sdn4t9.Reminder?>()) {
      return (data != null ? _i6sdn4t9.Reminder.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iq6mamde.ScanRecord?>()) {
      return (data != null ? _iq6mamde.ScanRecord.fromJson(data) : null) as T;
    }
    if (t == List<_i52dfp3m.ScanRecord>) {
      return (data as List)
              .map((e) => deserialize<_i52dfp3m.ScanRecord>(e))
              .toList()
          as T;
    }
    if (t == List<_ii8o3yrb.FamilyAlert>) {
      return (data as List)
              .map((e) => deserialize<_ii8o3yrb.FamilyAlert>(e))
              .toList()
          as T;
    }
    if (t == List<_i9vh9ykc.Reminder>) {
      return (data as List)
              .map((e) => deserialize<_i9vh9ykc.Reminder>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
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
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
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
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _ith6zf6y.FamilyAlert:
        return _ith6zf6y.FamilyAlert.t;
      case _i6sdn4t9.Reminder:
        return _i6sdn4t9.Reminder.t;
      case _iq6mamde.ScanRecord:
        return _iq6mamde.ScanRecord.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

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
    try {
      return _isp.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
