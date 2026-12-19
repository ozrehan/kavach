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

/// Alert shown to family when a check is RISKY or FRAUD.
abstract class FamilyAlert
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FamilyAlert._({
    this.id,
    required this.message,
    required this.verdict,
    required this.seen,
    this.locationText,
    required this.createdAt,
  });

  factory FamilyAlert({
    int? id,
    required String message,
    required String verdict,
    required bool seen,
    String? locationText,
    required DateTime createdAt,
  }) = _FamilyAlertImpl;

  factory FamilyAlert.fromJson(Map<String, dynamic> jsonSerialization) {
    return FamilyAlert(
      id: jsonSerialization['id'] as int?,
      message: jsonSerialization['message'] as String,
      verdict: jsonSerialization['verdict'] as String,
      seen: _is.BoolJsonExtension.fromJson(jsonSerialization['seen']),
      locationText: jsonSerialization['locationText'] as String?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = FamilyAlertTable();

  static const db = FamilyAlertRepository._();

  @override
  int? id;

  String message;

  String verdict;

  bool seen;

  String? locationText;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FamilyAlert]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FamilyAlert copyWith({
    int? id,
    String? message,
    String? verdict,
    bool? seen,
    String? locationText,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FamilyAlert',
      if (id != null) 'id': id,
      'message': message,
      'verdict': verdict,
      'seen': seen,
      if (locationText != null) 'locationText': locationText,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FamilyAlert',
      if (id != null) 'id': id,
      'message': message,
      'verdict': verdict,
      'seen': seen,
      if (locationText != null) 'locationText': locationText,
      'createdAt': createdAt.toJson(),
    };
  }

  static FamilyAlertInclude include() {
    return FamilyAlertInclude._();
  }

  static FamilyAlertIncludeList includeList({
    _is.WhereExpressionBuilder<FamilyAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyAlertTable>? orderBy,
    _is.OrderByListBuilder<FamilyAlertTable>? orderByList,
    FamilyAlertInclude? include,
  }) {
    return FamilyAlertIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FamilyAlert.t),
      orderByList: orderByList?.call(FamilyAlert.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FamilyAlertImpl extends FamilyAlert {
  _FamilyAlertImpl({
    int? id,
    required String message,
    required String verdict,
    required bool seen,
    String? locationText,
    required DateTime createdAt,
  }) : super._(
         id: id,
         message: message,
         verdict: verdict,
         seen: seen,
         locationText: locationText,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [FamilyAlert]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FamilyAlert copyWith({
    Object? id = _Undefined,
    String? message,
    String? verdict,
    bool? seen,
    Object? locationText = _Undefined,
    DateTime? createdAt,
  }) {
    return FamilyAlert(
      id: id is int? ? id : this.id,
      message: message ?? this.message,
      verdict: verdict ?? this.verdict,
      seen: seen ?? this.seen,
      locationText: locationText is String? ? locationText : this.locationText,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class FamilyAlertUpdateTable extends _is.UpdateTable<FamilyAlertTable> {
  FamilyAlertUpdateTable(super.table);

  _is.ColumnValue<String, String> message(String value) => _is.ColumnValue(
    table.message,
    value,
  );

  _is.ColumnValue<String, String> verdict(String value) => _is.ColumnValue(
    table.verdict,
    value,
  );

  _is.ColumnValue<bool, bool> seen(bool value) => _is.ColumnValue(
    table.seen,
    value,
  );

  _is.ColumnValue<String, String> locationText(String? value) =>
      _is.ColumnValue(
        table.locationText,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class FamilyAlertTable extends _is.Table<int?> {
  FamilyAlertTable({super.tableRelation}) : super(tableName: 'family_alert') {
    updateTable = FamilyAlertUpdateTable(this);
    message = _is.ColumnString(
      'message',
      this,
    );
    verdict = _is.ColumnString(
      'verdict',
      this,
    );
    seen = _is.ColumnBool(
      'seen',
      this,
    );
    locationText = _is.ColumnString(
      'locationText',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final FamilyAlertUpdateTable updateTable;

  late final _is.ColumnString message;

  late final _is.ColumnString verdict;

  late final _is.ColumnBool seen;

  late final _is.ColumnString locationText;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    message,
    verdict,
    seen,
    locationText,
    createdAt,
  ];
}

class FamilyAlertInclude extends _is.IncludeObject {
  FamilyAlertInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FamilyAlert.t;
}

class FamilyAlertIncludeList extends _is.IncludeList {
  FamilyAlertIncludeList._({
    _is.WhereExpressionBuilder<FamilyAlertTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FamilyAlert.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FamilyAlert.t;
}

class FamilyAlertRepository {
  const FamilyAlertRepository._();

  /// Returns a list of [FamilyAlert]s matching the given query parameters.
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
  Future<List<FamilyAlert>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyAlertTable>? orderBy,
    _is.OrderByListBuilder<FamilyAlertTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FamilyAlert>(
      where: where?.call(FamilyAlert.t),
      orderBy: orderBy?.call(FamilyAlert.t),
      orderByList: orderByList?.call(FamilyAlert.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FamilyAlert]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FamilyAlert.t`.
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
  _ida.Stream<List<FamilyAlert>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyAlertTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyAlertTable>? orderBy,
    _is.OrderByListBuilder<FamilyAlertTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FamilyAlert>(
      where: where?.call(FamilyAlert.t),
      orderBy: orderBy?.call(FamilyAlert.t),
      orderByList: orderByList?.call(FamilyAlert.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FamilyAlert] matching the given query parameters.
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
  Future<FamilyAlert?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyAlertTable>? where,
    int? offset,
    _is.OrderByBuilder<FamilyAlertTable>? orderBy,
    _is.OrderByListBuilder<FamilyAlertTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FamilyAlert>(
      where: where?.call(FamilyAlert.t),
      orderBy: orderBy?.call(FamilyAlert.t),
      orderByList: orderByList?.call(FamilyAlert.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FamilyAlert] by its [id] or null if no such row exists.
  Future<FamilyAlert?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FamilyAlert>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FamilyAlert]s in the list and returns the inserted rows.
  ///
  /// The returned [FamilyAlert]s will have their `id` fields set.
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
  Future<List<FamilyAlert>> insert(
    _is.DatabaseSession session,
    List<FamilyAlert> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FamilyAlert>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FamilyAlert] and returns the inserted row.
  ///
  /// The returned [FamilyAlert] will have its `id` field set.
  Future<FamilyAlert> insertRow(
    _is.DatabaseSession session,
    FamilyAlert row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FamilyAlert>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FamilyAlert]s in the list and returns the resulting rows.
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
  /// The returned [FamilyAlert]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FamilyAlert>> upsert(
    _is.DatabaseSession session,
    List<FamilyAlert> rows, {
    required _is.ColumnSelections<FamilyAlertTable> conflictColumns,
    _is.ColumnSelections<FamilyAlertTable>? updateColumns,
    _is.WhereExpressionBuilder<FamilyAlertTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FamilyAlert>(
      rows,
      conflictColumns: conflictColumns(FamilyAlert.t),
      updateColumns: updateColumns?.call(FamilyAlert.t),
      updateWhere: updateWhere?.call(FamilyAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FamilyAlert] and returns the resulting row.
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
  /// The returned [FamilyAlert] will have its `id` field set.
  Future<FamilyAlert?> upsertRow(
    _is.DatabaseSession session,
    FamilyAlert row, {
    required _is.ColumnSelections<FamilyAlertTable> conflictColumns,
    _is.ColumnSelections<FamilyAlertTable>? updateColumns,
    _is.WhereExpressionBuilder<FamilyAlertTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FamilyAlert>(
      row,
      conflictColumns: conflictColumns(FamilyAlert.t),
      updateColumns: updateColumns?.call(FamilyAlert.t),
      updateWhere: updateWhere?.call(FamilyAlert.t),
      transaction: transaction,
    );
  }

  /// Updates all [FamilyAlert]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FamilyAlert>> update(
    _is.DatabaseSession session,
    List<FamilyAlert> rows, {
    _is.ColumnSelections<FamilyAlertTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FamilyAlert>(
      rows,
      columns: columns?.call(FamilyAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FamilyAlert]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FamilyAlert> updateRow(
    _is.DatabaseSession session,
    FamilyAlert row, {
    _is.ColumnSelections<FamilyAlertTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FamilyAlert>(
      row,
      columns: columns?.call(FamilyAlert.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FamilyAlert] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FamilyAlert?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FamilyAlertUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FamilyAlert>(
      id,
      columnValues: columnValues(FamilyAlert.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FamilyAlert]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FamilyAlert>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FamilyAlertUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FamilyAlertTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FamilyAlertTable>? orderBy,
    _is.OrderByListBuilder<FamilyAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FamilyAlert>(
      columnValues: columnValues(FamilyAlert.t.updateTable),
      where: where(FamilyAlert.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FamilyAlert.t),
      orderByList: orderByList?.call(FamilyAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FamilyAlert]s in the list and returns the deleted rows.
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
  Future<List<FamilyAlert>> delete(
    _is.DatabaseSession session,
    List<FamilyAlert> rows, {
    _is.OrderByBuilder<FamilyAlertTable>? orderBy,
    _is.OrderByListBuilder<FamilyAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FamilyAlert>(
      rows,
      orderBy: orderBy?.call(FamilyAlert.t),
      orderByList: orderByList?.call(FamilyAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FamilyAlert].
  Future<FamilyAlert> deleteRow(
    _is.DatabaseSession session,
    FamilyAlert row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FamilyAlert>(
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
  Future<List<FamilyAlert>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FamilyAlertTable> where,
    _is.OrderByBuilder<FamilyAlertTable>? orderBy,
    _is.OrderByListBuilder<FamilyAlertTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FamilyAlert>(
      where: where(FamilyAlert.t),
      orderBy: orderBy?.call(FamilyAlert.t),
      orderByList: orderByList?.call(FamilyAlert.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FamilyAlertTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FamilyAlert>(
      where: where?.call(FamilyAlert.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FamilyAlert] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FamilyAlertTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FamilyAlert>(
      where: where(FamilyAlert.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
