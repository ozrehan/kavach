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
import 'package:serverpod/serverpod.dart' as _is;

/// One scan/check done by a user (voice, camera OCR, or typed text).
abstract class ScanRecord
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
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
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = ScanRecordTable();

  static const db = ScanRecordRepository._();

  @override
  int? id;

  String userName;

  String mode;

  String inputType;

  String rawText;

  String summary;

  String verdict;

  String language;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ScanRecord]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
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

  static ScanRecordInclude include() {
    return ScanRecordInclude._();
  }

  static ScanRecordIncludeList includeList({
    _is.WhereExpressionBuilder<ScanRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ScanRecordTable>? orderBy,
    _is.OrderByListBuilder<ScanRecordTable>? orderByList,
    ScanRecordInclude? include,
  }) {
    return ScanRecordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ScanRecord.t),
      orderByList: orderByList?.call(ScanRecord.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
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
  @_is.useResult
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

class ScanRecordUpdateTable extends _is.UpdateTable<ScanRecordTable> {
  ScanRecordUpdateTable(super.table);

  _is.ColumnValue<String, String> userName(String value) => _is.ColumnValue(
    table.userName,
    value,
  );

  _is.ColumnValue<String, String> mode(String value) => _is.ColumnValue(
    table.mode,
    value,
  );

  _is.ColumnValue<String, String> inputType(String value) => _is.ColumnValue(
    table.inputType,
    value,
  );

  _is.ColumnValue<String, String> rawText(String value) => _is.ColumnValue(
    table.rawText,
    value,
  );

  _is.ColumnValue<String, String> summary(String value) => _is.ColumnValue(
    table.summary,
    value,
  );

  _is.ColumnValue<String, String> verdict(String value) => _is.ColumnValue(
    table.verdict,
    value,
  );

  _is.ColumnValue<String, String> language(String value) => _is.ColumnValue(
    table.language,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class ScanRecordTable extends _is.Table<int?> {
  ScanRecordTable({super.tableRelation}) : super(tableName: 'scan_record') {
    updateTable = ScanRecordUpdateTable(this);
    userName = _is.ColumnString(
      'userName',
      this,
    );
    mode = _is.ColumnString(
      'mode',
      this,
    );
    inputType = _is.ColumnString(
      'inputType',
      this,
    );
    rawText = _is.ColumnString(
      'rawText',
      this,
    );
    summary = _is.ColumnString(
      'summary',
      this,
    );
    verdict = _is.ColumnString(
      'verdict',
      this,
    );
    language = _is.ColumnString(
      'language',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final ScanRecordUpdateTable updateTable;

  late final _is.ColumnString userName;

  late final _is.ColumnString mode;

  late final _is.ColumnString inputType;

  late final _is.ColumnString rawText;

  late final _is.ColumnString summary;

  late final _is.ColumnString verdict;

  late final _is.ColumnString language;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    userName,
    mode,
    inputType,
    rawText,
    summary,
    verdict,
    language,
    createdAt,
  ];
}

class ScanRecordInclude extends _is.IncludeObject {
  ScanRecordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ScanRecord.t;
}

class ScanRecordIncludeList extends _is.IncludeList {
  ScanRecordIncludeList._({
    _is.WhereExpressionBuilder<ScanRecordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ScanRecord.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ScanRecord.t;
}

class ScanRecordRepository {
  const ScanRecordRepository._();

  /// Returns a list of [ScanRecord]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<ScanRecord>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ScanRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ScanRecordTable>? orderBy,
    _is.OrderByListBuilder<ScanRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ScanRecord>(
      where: where?.call(ScanRecord.t),
      orderBy: orderBy?.call(ScanRecord.t),
      orderByList: orderByList?.call(ScanRecord.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ScanRecord]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `ScanRecord.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<ScanRecord>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ScanRecordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ScanRecordTable>? orderBy,
    _is.OrderByListBuilder<ScanRecordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ScanRecord>(
      where: where?.call(ScanRecord.t),
      orderBy: orderBy?.call(ScanRecord.t),
      orderByList: orderByList?.call(ScanRecord.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ScanRecord] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<ScanRecord?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ScanRecordTable>? where,
    int? offset,
    _is.OrderByBuilder<ScanRecordTable>? orderBy,
    _is.OrderByListBuilder<ScanRecordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ScanRecord>(
      where: where?.call(ScanRecord.t),
      orderBy: orderBy?.call(ScanRecord.t),
      orderByList: orderByList?.call(ScanRecord.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ScanRecord] by its [id] or null if no such row exists.
  Future<ScanRecord?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ScanRecord>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ScanRecord]s in the list and returns the inserted rows.
  ///
  /// The returned [ScanRecord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ScanRecord>> insert(
    _is.DatabaseSession session,
    List<ScanRecord> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ScanRecord>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ScanRecord] and returns the inserted row.
  ///
  /// The returned [ScanRecord] will have its `id` field set.
  Future<ScanRecord> insertRow(
    _is.DatabaseSession session,
    ScanRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ScanRecord>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ScanRecord]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [ScanRecord]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ScanRecord>> upsert(
    _is.DatabaseSession session,
    List<ScanRecord> rows, {
    required _is.ColumnSelections<ScanRecordTable> conflictColumns,
    _is.ColumnSelections<ScanRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<ScanRecordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ScanRecord>(
      rows,
      conflictColumns: conflictColumns(ScanRecord.t),
      updateColumns: updateColumns?.call(ScanRecord.t),
      updateWhere: updateWhere?.call(ScanRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ScanRecord] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [ScanRecord] will have its `id` field set.
  Future<ScanRecord?> upsertRow(
    _is.DatabaseSession session,
    ScanRecord row, {
    required _is.ColumnSelections<ScanRecordTable> conflictColumns,
    _is.ColumnSelections<ScanRecordTable>? updateColumns,
    _is.WhereExpressionBuilder<ScanRecordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ScanRecord>(
      row,
      conflictColumns: conflictColumns(ScanRecord.t),
      updateColumns: updateColumns?.call(ScanRecord.t),
      updateWhere: updateWhere?.call(ScanRecord.t),
      transaction: transaction,
    );
  }

  /// Updates all [ScanRecord]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ScanRecord>> update(
    _is.DatabaseSession session,
    List<ScanRecord> rows, {
    _is.ColumnSelections<ScanRecordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ScanRecord>(
      rows,
      columns: columns?.call(ScanRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ScanRecord]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ScanRecord> updateRow(
    _is.DatabaseSession session,
    ScanRecord row, {
    _is.ColumnSelections<ScanRecordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ScanRecord>(
      row,
      columns: columns?.call(ScanRecord.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ScanRecord] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ScanRecord?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ScanRecordUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ScanRecord>(
      id,
      columnValues: columnValues(ScanRecord.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ScanRecord]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ScanRecord>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ScanRecordUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ScanRecordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ScanRecordTable>? orderBy,
    _is.OrderByListBuilder<ScanRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ScanRecord>(
      columnValues: columnValues(ScanRecord.t.updateTable),
      where: where(ScanRecord.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ScanRecord.t),
      orderByList: orderByList?.call(ScanRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ScanRecord]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ScanRecord>> delete(
    _is.DatabaseSession session,
    List<ScanRecord> rows, {
    _is.OrderByBuilder<ScanRecordTable>? orderBy,
    _is.OrderByListBuilder<ScanRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ScanRecord>(
      rows,
      orderBy: orderBy?.call(ScanRecord.t),
      orderByList: orderByList?.call(ScanRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ScanRecord].
  Future<ScanRecord> deleteRow(
    _is.DatabaseSession session,
    ScanRecord row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ScanRecord>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ScanRecord>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ScanRecordTable> where,
    _is.OrderByBuilder<ScanRecordTable>? orderBy,
    _is.OrderByListBuilder<ScanRecordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ScanRecord>(
      where: where(ScanRecord.t),
      orderBy: orderBy?.call(ScanRecord.t),
      orderByList: orderByList?.call(ScanRecord.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ScanRecordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ScanRecord>(
      where: where?.call(ScanRecord.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ScanRecord] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ScanRecordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ScanRecord>(
      where: where(ScanRecord.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
