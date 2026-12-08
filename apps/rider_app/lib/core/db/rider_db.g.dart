// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'rider_db.dart';

// ignore_for_file: type=lint
class $StopsTable extends Stops with TableInfo<$StopsTable, Stop> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StopsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _orderIdMeta = const VerificationMeta(
    'orderId',
  );
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stopSeqMeta = const VerificationMeta(
    'stopSeq',
  );
  @override
  late final GeneratedColumn<int> stopSeq = GeneratedColumn<int>(
    'stop_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressTextMeta = const VerificationMeta(
    'addressText',
  );
  @override
  late final GeneratedColumn<String> addressText = GeneratedColumn<String>(
    'address_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lngMeta = const VerificationMeta('lng');
  @override
  late final GeneratedColumn<double> lng = GeneratedColumn<double>(
    'lng',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _instructionsMeta = const VerificationMeta(
    'instructions',
  );
  @override
  late final GeneratedColumn<String> instructions = GeneratedColumn<String>(
    'instructions',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemsJsonMeta = const VerificationMeta(
    'itemsJson',
  );
  @override
  late final GeneratedColumn<String> itemsJson = GeneratedColumn<String>(
    'items_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverStatusMeta = const VerificationMeta(
    'serverStatus',
  );
  @override
  late final GeneratedColumn<String> serverStatus = GeneratedColumn<String>(
    'server_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    orderId,
    date,
    stopSeq,
    customerName,
    addressText,
    lat,
    lng,
    instructions,
    itemsJson,
    serverStatus,
    reason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stops';
  @override
  VerificationContext validateIntegrity(
    Insertable<Stop> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('order_id')) {
      context.handle(
        _orderIdMeta,
        orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('stop_seq')) {
      context.handle(
        _stopSeqMeta,
        stopSeq.isAcceptableOrUnknown(data['stop_seq']!, _stopSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_stopSeqMeta);
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_customerNameMeta);
    }
    if (data.containsKey('address_text')) {
      context.handle(
        _addressTextMeta,
        addressText.isAcceptableOrUnknown(
          data['address_text']!,
          _addressTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_addressTextMeta);
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    }
    if (data.containsKey('lng')) {
      context.handle(
        _lngMeta,
        lng.isAcceptableOrUnknown(data['lng']!, _lngMeta),
      );
    }
    if (data.containsKey('instructions')) {
      context.handle(
        _instructionsMeta,
        instructions.isAcceptableOrUnknown(
          data['instructions']!,
          _instructionsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_instructionsMeta);
    }
    if (data.containsKey('items_json')) {
      context.handle(
        _itemsJsonMeta,
        itemsJson.isAcceptableOrUnknown(data['items_json']!, _itemsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_itemsJsonMeta);
    }
    if (data.containsKey('server_status')) {
      context.handle(
        _serverStatusMeta,
        serverStatus.isAcceptableOrUnknown(
          data['server_status']!,
          _serverStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverStatusMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {orderId};
  @override
  Stop map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Stop(
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      stopSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stop_seq'],
      )!,
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      )!,
      addressText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address_text'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      ),
      lng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lng'],
      ),
      instructions: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instructions'],
      )!,
      itemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}items_json'],
      )!,
      serverStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_status'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
    );
  }

  @override
  $StopsTable createAlias(String alias) {
    return $StopsTable(attachedDatabase, alias);
  }
}

class Stop extends DataClass implements Insertable<Stop> {
  final String orderId;
  final String date;
  final int stopSeq;
  final String customerName;
  final String addressText;
  final double? lat;
  final double? lng;
  final String instructions;

  /// Items as JSON: [{productId, name, unit, qty}] (see core/stop_items.dart).
  final String itemsJson;

  /// Order status on the server when last fetched or synced.
  final String serverStatus;
  final String? reason;
  const Stop({
    required this.orderId,
    required this.date,
    required this.stopSeq,
    required this.customerName,
    required this.addressText,
    this.lat,
    this.lng,
    required this.instructions,
    required this.itemsJson,
    required this.serverStatus,
    this.reason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['order_id'] = Variable<String>(orderId);
    map['date'] = Variable<String>(date);
    map['stop_seq'] = Variable<int>(stopSeq);
    map['customer_name'] = Variable<String>(customerName);
    map['address_text'] = Variable<String>(addressText);
    if (!nullToAbsent || lat != null) {
      map['lat'] = Variable<double>(lat);
    }
    if (!nullToAbsent || lng != null) {
      map['lng'] = Variable<double>(lng);
    }
    map['instructions'] = Variable<String>(instructions);
    map['items_json'] = Variable<String>(itemsJson);
    map['server_status'] = Variable<String>(serverStatus);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    return map;
  }

  StopsCompanion toCompanion(bool nullToAbsent) {
    return StopsCompanion(
      orderId: Value(orderId),
      date: Value(date),
      stopSeq: Value(stopSeq),
      customerName: Value(customerName),
      addressText: Value(addressText),
      lat: lat == null && nullToAbsent ? const Value.absent() : Value(lat),
      lng: lng == null && nullToAbsent ? const Value.absent() : Value(lng),
      instructions: Value(instructions),
      itemsJson: Value(itemsJson),
      serverStatus: Value(serverStatus),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
    );
  }

  factory Stop.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Stop(
      orderId: serializer.fromJson<String>(json['orderId']),
      date: serializer.fromJson<String>(json['date']),
      stopSeq: serializer.fromJson<int>(json['stopSeq']),
      customerName: serializer.fromJson<String>(json['customerName']),
      addressText: serializer.fromJson<String>(json['addressText']),
      lat: serializer.fromJson<double?>(json['lat']),
      lng: serializer.fromJson<double?>(json['lng']),
      instructions: serializer.fromJson<String>(json['instructions']),
      itemsJson: serializer.fromJson<String>(json['itemsJson']),
      serverStatus: serializer.fromJson<String>(json['serverStatus']),
      reason: serializer.fromJson<String?>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'orderId': serializer.toJson<String>(orderId),
      'date': serializer.toJson<String>(date),
      'stopSeq': serializer.toJson<int>(stopSeq),
      'customerName': serializer.toJson<String>(customerName),
      'addressText': serializer.toJson<String>(addressText),
      'lat': serializer.toJson<double?>(lat),
      'lng': serializer.toJson<double?>(lng),
      'instructions': serializer.toJson<String>(instructions),
      'itemsJson': serializer.toJson<String>(itemsJson),
      'serverStatus': serializer.toJson<String>(serverStatus),
      'reason': serializer.toJson<String?>(reason),
    };
  }

  Stop copyWith({
    String? orderId,
    String? date,
    int? stopSeq,
    String? customerName,
    String? addressText,
    Value<double?> lat = const Value.absent(),
    Value<double?> lng = const Value.absent(),
    String? instructions,
    String? itemsJson,
    String? serverStatus,
    Value<String?> reason = const Value.absent(),
  }) => Stop(
    orderId: orderId ?? this.orderId,
    date: date ?? this.date,
    stopSeq: stopSeq ?? this.stopSeq,
    customerName: customerName ?? this.customerName,
    addressText: addressText ?? this.addressText,
    lat: lat.present ? lat.value : this.lat,
    lng: lng.present ? lng.value : this.lng,
    instructions: instructions ?? this.instructions,
    itemsJson: itemsJson ?? this.itemsJson,
    serverStatus: serverStatus ?? this.serverStatus,
    reason: reason.present ? reason.value : this.reason,
  );
  Stop copyWithCompanion(StopsCompanion data) {
    return Stop(
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      date: data.date.present ? data.date.value : this.date,
      stopSeq: data.stopSeq.present ? data.stopSeq.value : this.stopSeq,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      addressText: data.addressText.present
          ? data.addressText.value
          : this.addressText,
      lat: data.lat.present ? data.lat.value : this.lat,
      lng: data.lng.present ? data.lng.value : this.lng,
      instructions: data.instructions.present
          ? data.instructions.value
          : this.instructions,
      itemsJson: data.itemsJson.present ? data.itemsJson.value : this.itemsJson,
      serverStatus: data.serverStatus.present
          ? data.serverStatus.value
          : this.serverStatus,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Stop(')
          ..write('orderId: $orderId, ')
          ..write('date: $date, ')
          ..write('stopSeq: $stopSeq, ')
          ..write('customerName: $customerName, ')
          ..write('addressText: $addressText, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('instructions: $instructions, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('serverStatus: $serverStatus, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    orderId,
    date,
    stopSeq,
    customerName,
    addressText,
    lat,
    lng,
    instructions,
    itemsJson,
    serverStatus,
    reason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Stop &&
          other.orderId == this.orderId &&
          other.date == this.date &&
          other.stopSeq == this.stopSeq &&
          other.customerName == this.customerName &&
          other.addressText == this.addressText &&
          other.lat == this.lat &&
          other.lng == this.lng &&
          other.instructions == this.instructions &&
          other.itemsJson == this.itemsJson &&
          other.serverStatus == this.serverStatus &&
          other.reason == this.reason);
}

class StopsCompanion extends UpdateCompanion<Stop> {
  final Value<String> orderId;
  final Value<String> date;
  final Value<int> stopSeq;
  final Value<String> customerName;
  final Value<String> addressText;
  final Value<double?> lat;
  final Value<double?> lng;
  final Value<String> instructions;
  final Value<String> itemsJson;
  final Value<String> serverStatus;
  final Value<String?> reason;
  final Value<int> rowid;
  const StopsCompanion({
    this.orderId = const Value.absent(),
    this.date = const Value.absent(),
    this.stopSeq = const Value.absent(),
    this.customerName = const Value.absent(),
    this.addressText = const Value.absent(),
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.instructions = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.serverStatus = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StopsCompanion.insert({
    required String orderId,
    required String date,
    required int stopSeq,
    required String customerName,
    required String addressText,
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    required String instructions,
    required String itemsJson,
    required String serverStatus,
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : orderId = Value(orderId),
       date = Value(date),
       stopSeq = Value(stopSeq),
       customerName = Value(customerName),
       addressText = Value(addressText),
       instructions = Value(instructions),
       itemsJson = Value(itemsJson),
       serverStatus = Value(serverStatus);
  static Insertable<Stop> custom({
    Expression<String>? orderId,
    Expression<String>? date,
    Expression<int>? stopSeq,
    Expression<String>? customerName,
    Expression<String>? addressText,
    Expression<double>? lat,
    Expression<double>? lng,
    Expression<String>? instructions,
    Expression<String>? itemsJson,
    Expression<String>? serverStatus,
    Expression<String>? reason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (orderId != null) 'order_id': orderId,
      if (date != null) 'date': date,
      if (stopSeq != null) 'stop_seq': stopSeq,
      if (customerName != null) 'customer_name': customerName,
      if (addressText != null) 'address_text': addressText,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (instructions != null) 'instructions': instructions,
      if (itemsJson != null) 'items_json': itemsJson,
      if (serverStatus != null) 'server_status': serverStatus,
      if (reason != null) 'reason': reason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StopsCompanion copyWith({
    Value<String>? orderId,
    Value<String>? date,
    Value<int>? stopSeq,
    Value<String>? customerName,
    Value<String>? addressText,
    Value<double?>? lat,
    Value<double?>? lng,
    Value<String>? instructions,
    Value<String>? itemsJson,
    Value<String>? serverStatus,
    Value<String?>? reason,
    Value<int>? rowid,
  }) {
    return StopsCompanion(
      orderId: orderId ?? this.orderId,
      date: date ?? this.date,
      stopSeq: stopSeq ?? this.stopSeq,
      customerName: customerName ?? this.customerName,
      addressText: addressText ?? this.addressText,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      instructions: instructions ?? this.instructions,
      itemsJson: itemsJson ?? this.itemsJson,
      serverStatus: serverStatus ?? this.serverStatus,
      reason: reason ?? this.reason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (stopSeq.present) {
      map['stop_seq'] = Variable<int>(stopSeq.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (addressText.present) {
      map['address_text'] = Variable<String>(addressText.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lng.present) {
      map['lng'] = Variable<double>(lng.value);
    }
    if (instructions.present) {
      map['instructions'] = Variable<String>(instructions.value);
    }
    if (itemsJson.present) {
      map['items_json'] = Variable<String>(itemsJson.value);
    }
    if (serverStatus.present) {
      map['server_status'] = Variable<String>(serverStatus.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StopsCompanion(')
          ..write('orderId: $orderId, ')
          ..write('date: $date, ')
          ..write('stopSeq: $stopSeq, ')
          ..write('customerName: $customerName, ')
          ..write('addressText: $addressText, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('instructions: $instructions, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('serverStatus: $serverStatus, ')
          ..write('reason: $reason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShiftsTable extends Shifts with TableInfo<$ShiftsTable, Shift> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShiftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _riderIdMeta = const VerificationMeta(
    'riderId',
  );
  @override
  late final GeneratedColumn<String> riderId = GeneratedColumn<String>(
    'rider_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
    'date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _anchorJsonMeta = const VerificationMeta(
    'anchorJson',
  );
  @override
  late final GeneratedColumn<String> anchorJson = GeneratedColumn<String>(
    'anchor_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lockoutMeta = const VerificationMeta(
    'lockout',
  );
  @override
  late final GeneratedColumn<String> lockout = GeneratedColumn<String>(
    'lockout',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    riderId,
    date,
    anchorJson,
    lockout,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shifts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Shift> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('rider_id')) {
      context.handle(
        _riderIdMeta,
        riderId.isAcceptableOrUnknown(data['rider_id']!, _riderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_riderIdMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
        _dateMeta,
        date.isAcceptableOrUnknown(data['date']!, _dateMeta),
      );
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('anchor_json')) {
      context.handle(
        _anchorJsonMeta,
        anchorJson.isAcceptableOrUnknown(data['anchor_json']!, _anchorJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_anchorJsonMeta);
    }
    if (data.containsKey('lockout')) {
      context.handle(
        _lockoutMeta,
        lockout.isAcceptableOrUnknown(data['lockout']!, _lockoutMeta),
      );
    } else if (isInserting) {
      context.missing(_lockoutMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Shift map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Shift(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      riderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rider_id'],
      )!,
      date: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date'],
      )!,
      anchorJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchor_json'],
      )!,
      lockout: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lockout'],
      )!,
    );
  }

  @override
  $ShiftsTable createAlias(String alias) {
    return $ShiftsTable(attachedDatabase, alias);
  }
}

class Shift extends DataClass implements Insertable<Shift> {
  final int id;
  final String riderId;
  final String date;
  final String anchorJson;
  final String lockout;
  const Shift({
    required this.id,
    required this.riderId,
    required this.date,
    required this.anchorJson,
    required this.lockout,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['rider_id'] = Variable<String>(riderId);
    map['date'] = Variable<String>(date);
    map['anchor_json'] = Variable<String>(anchorJson);
    map['lockout'] = Variable<String>(lockout);
    return map;
  }

  ShiftsCompanion toCompanion(bool nullToAbsent) {
    return ShiftsCompanion(
      id: Value(id),
      riderId: Value(riderId),
      date: Value(date),
      anchorJson: Value(anchorJson),
      lockout: Value(lockout),
    );
  }

  factory Shift.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Shift(
      id: serializer.fromJson<int>(json['id']),
      riderId: serializer.fromJson<String>(json['riderId']),
      date: serializer.fromJson<String>(json['date']),
      anchorJson: serializer.fromJson<String>(json['anchorJson']),
      lockout: serializer.fromJson<String>(json['lockout']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'riderId': serializer.toJson<String>(riderId),
      'date': serializer.toJson<String>(date),
      'anchorJson': serializer.toJson<String>(anchorJson),
      'lockout': serializer.toJson<String>(lockout),
    };
  }

  Shift copyWith({
    int? id,
    String? riderId,
    String? date,
    String? anchorJson,
    String? lockout,
  }) => Shift(
    id: id ?? this.id,
    riderId: riderId ?? this.riderId,
    date: date ?? this.date,
    anchorJson: anchorJson ?? this.anchorJson,
    lockout: lockout ?? this.lockout,
  );
  Shift copyWithCompanion(ShiftsCompanion data) {
    return Shift(
      id: data.id.present ? data.id.value : this.id,
      riderId: data.riderId.present ? data.riderId.value : this.riderId,
      date: data.date.present ? data.date.value : this.date,
      anchorJson: data.anchorJson.present
          ? data.anchorJson.value
          : this.anchorJson,
      lockout: data.lockout.present ? data.lockout.value : this.lockout,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Shift(')
          ..write('id: $id, ')
          ..write('riderId: $riderId, ')
          ..write('date: $date, ')
          ..write('anchorJson: $anchorJson, ')
          ..write('lockout: $lockout')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, riderId, date, anchorJson, lockout);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Shift &&
          other.id == this.id &&
          other.riderId == this.riderId &&
          other.date == this.date &&
          other.anchorJson == this.anchorJson &&
          other.lockout == this.lockout);
}

class ShiftsCompanion extends UpdateCompanion<Shift> {
  final Value<int> id;
  final Value<String> riderId;
  final Value<String> date;
  final Value<String> anchorJson;
  final Value<String> lockout;
  const ShiftsCompanion({
    this.id = const Value.absent(),
    this.riderId = const Value.absent(),
    this.date = const Value.absent(),
    this.anchorJson = const Value.absent(),
    this.lockout = const Value.absent(),
  });
  ShiftsCompanion.insert({
    this.id = const Value.absent(),
    required String riderId,
    required String date,
    required String anchorJson,
    required String lockout,
  }) : riderId = Value(riderId),
       date = Value(date),
       anchorJson = Value(anchorJson),
       lockout = Value(lockout);
  static Insertable<Shift> custom({
    Expression<int>? id,
    Expression<String>? riderId,
    Expression<String>? date,
    Expression<String>? anchorJson,
    Expression<String>? lockout,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (riderId != null) 'rider_id': riderId,
      if (date != null) 'date': date,
      if (anchorJson != null) 'anchor_json': anchorJson,
      if (lockout != null) 'lockout': lockout,
    });
  }

  ShiftsCompanion copyWith({
    Value<int>? id,
    Value<String>? riderId,
    Value<String>? date,
    Value<String>? anchorJson,
    Value<String>? lockout,
  }) {
    return ShiftsCompanion(
      id: id ?? this.id,
      riderId: riderId ?? this.riderId,
      date: date ?? this.date,
      anchorJson: anchorJson ?? this.anchorJson,
      lockout: lockout ?? this.lockout,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (riderId.present) {
      map['rider_id'] = Variable<String>(riderId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (anchorJson.present) {
      map['anchor_json'] = Variable<String>(anchorJson.value);
    }
    if (lockout.present) {
      map['lockout'] = Variable<String>(lockout.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShiftsCompanion(')
          ..write('id: $id, ')
          ..write('riderId: $riderId, ')
          ..write('date: $date, ')
          ..write('anchorJson: $anchorJson, ')
          ..write('lockout: $lockout')
          ..write(')'))
        .toString();
  }
}

class $PendingEventsTable extends PendingEvents
    with TableInfo<$PendingEventsTable, PendingEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PendingEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta(
    'orderId',
  );
  @override
  late final GeneratedColumn<String> orderId = GeneratedColumn<String>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoLocalPathMeta = const VerificationMeta(
    'photoLocalPath',
  );
  @override
  late final GeneratedColumn<String> photoLocalPath = GeneratedColumn<String>(
    'photo_local_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoUrlMeta = const VerificationMeta(
    'photoUrl',
  );
  @override
  late final GeneratedColumn<String> photoUrl = GeneratedColumn<String>(
    'photo_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _photoFailuresMeta = const VerificationMeta(
    'photoFailures',
  );
  @override
  late final GeneratedColumn<int> photoFailures = GeneratedColumn<int>(
    'photo_failures',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lngMeta = const VerificationMeta('lng');
  @override
  late final GeneratedColumn<double> lng = GeneratedColumn<double>(
    'lng',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _gpsTimeMsMeta = const VerificationMeta(
    'gpsTimeMs',
  );
  @override
  late final GeneratedColumn<int> gpsTimeMs = GeneratedColumn<int>(
    'gps_time_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _elapsedMsMeta = const VerificationMeta(
    'elapsedMs',
  );
  @override
  late final GeneratedColumn<int> elapsedMs = GeneratedColumn<int>(
    'elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bootCountMeta = const VerificationMeta(
    'bootCount',
  );
  @override
  late final GeneratedColumn<int> bootCount = GeneratedColumn<int>(
    'boot_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _anchorJsonMeta = const VerificationMeta(
    'anchorJson',
  );
  @override
  late final GeneratedColumn<String> anchorJson = GeneratedColumn<String>(
    'anchor_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bottlesReturnedMeta = const VerificationMeta(
    'bottlesReturned',
  );
  @override
  late final GeneratedColumn<int> bottlesReturned = GeneratedColumn<int>(
    'bottles_returned',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _outcomeMeta = const VerificationMeta(
    'outcome',
  );
  @override
  late final GeneratedColumn<String> outcome = GeneratedColumn<String>(
    'outcome',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _orderStatusMeta = const VerificationMeta(
    'orderStatus',
  );
  @override
  late final GeneratedColumn<String> orderStatus = GeneratedColumn<String>(
    'order_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _whyMeta = const VerificationMeta('why');
  @override
  late final GeneratedColumn<String> why = GeneratedColumn<String>(
    'why',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    eventId,
    orderId,
    action,
    reason,
    photoLocalPath,
    photoUrl,
    photoFailures,
    lat,
    lng,
    gpsTimeMs,
    elapsedMs,
    bootCount,
    anchorJson,
    state,
    bottlesReturned,
    outcome,
    orderStatus,
    why,
    lastError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pending_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<PendingEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    if (data.containsKey('order_id')) {
      context.handle(
        _orderIdMeta,
        orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('photo_local_path')) {
      context.handle(
        _photoLocalPathMeta,
        photoLocalPath.isAcceptableOrUnknown(
          data['photo_local_path']!,
          _photoLocalPathMeta,
        ),
      );
    }
    if (data.containsKey('photo_url')) {
      context.handle(
        _photoUrlMeta,
        photoUrl.isAcceptableOrUnknown(data['photo_url']!, _photoUrlMeta),
      );
    }
    if (data.containsKey('photo_failures')) {
      context.handle(
        _photoFailuresMeta,
        photoFailures.isAcceptableOrUnknown(
          data['photo_failures']!,
          _photoFailuresMeta,
        ),
      );
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    }
    if (data.containsKey('lng')) {
      context.handle(
        _lngMeta,
        lng.isAcceptableOrUnknown(data['lng']!, _lngMeta),
      );
    }
    if (data.containsKey('gps_time_ms')) {
      context.handle(
        _gpsTimeMsMeta,
        gpsTimeMs.isAcceptableOrUnknown(data['gps_time_ms']!, _gpsTimeMsMeta),
      );
    }
    if (data.containsKey('elapsed_ms')) {
      context.handle(
        _elapsedMsMeta,
        elapsedMs.isAcceptableOrUnknown(data['elapsed_ms']!, _elapsedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_elapsedMsMeta);
    }
    if (data.containsKey('boot_count')) {
      context.handle(
        _bootCountMeta,
        bootCount.isAcceptableOrUnknown(data['boot_count']!, _bootCountMeta),
      );
    } else if (isInserting) {
      context.missing(_bootCountMeta);
    }
    if (data.containsKey('anchor_json')) {
      context.handle(
        _anchorJsonMeta,
        anchorJson.isAcceptableOrUnknown(data['anchor_json']!, _anchorJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_anchorJsonMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('bottles_returned')) {
      context.handle(
        _bottlesReturnedMeta,
        bottlesReturned.isAcceptableOrUnknown(
          data['bottles_returned']!,
          _bottlesReturnedMeta,
        ),
      );
    }
    if (data.containsKey('outcome')) {
      context.handle(
        _outcomeMeta,
        outcome.isAcceptableOrUnknown(data['outcome']!, _outcomeMeta),
      );
    }
    if (data.containsKey('order_status')) {
      context.handle(
        _orderStatusMeta,
        orderStatus.isAcceptableOrUnknown(
          data['order_status']!,
          _orderStatusMeta,
        ),
      );
    }
    if (data.containsKey('why')) {
      context.handle(
        _whyMeta,
        why.isAcceptableOrUnknown(data['why']!, _whyMeta),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PendingEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PendingEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_id'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      photoLocalPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_local_path'],
      ),
      photoUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_url'],
      ),
      photoFailures: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}photo_failures'],
      )!,
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      ),
      lng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lng'],
      ),
      gpsTimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}gps_time_ms'],
      ),
      elapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}elapsed_ms'],
      )!,
      bootCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}boot_count'],
      )!,
      anchorJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchor_json'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      bottlesReturned: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bottles_returned'],
      )!,
      outcome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome'],
      ),
      orderStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_status'],
      ),
      why: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}why'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
    );
  }

  @override
  $PendingEventsTable createAlias(String alias) {
    return $PendingEventsTable(attachedDatabase, alias);
  }
}

class PendingEvent extends DataClass implements Insertable<PendingEvent> {
  /// Local insert order, so taps are sent in the order they happened.
  final int id;

  /// uuid v4 made at tap time. UNIQUE: queueing the same tap twice is a no-op,
  /// and the server stores results by this id, so a re-send is also harmless.
  final String eventId;
  final String orderId;
  final String action;
  final String? reason;
  final String? photoLocalPath;
  final String? photoUrl;

  /// Upload attempts Cloudinary refused (not counting "no network").
  final int photoFailures;
  final double? lat;
  final double? lng;
  final int? gpsTimeMs;
  final int elapsedMs;
  final int bootCount;
  final String anchorJson;
  final String state;

  /// Bottles the rider collected back at this stop (only meaningful when
  /// action == delivered; addition, for bottle-return tracking).
  final int bottlesReturned;

  /// Server answer (done / rejected): outcome, order status and reason code.
  final String? outcome;
  final String? orderStatus;
  final String? why;

  /// Last transient failure, shown in the sync queue ("No connection").
  final String? lastError;
  const PendingEvent({
    required this.id,
    required this.eventId,
    required this.orderId,
    required this.action,
    this.reason,
    this.photoLocalPath,
    this.photoUrl,
    required this.photoFailures,
    this.lat,
    this.lng,
    this.gpsTimeMs,
    required this.elapsedMs,
    required this.bootCount,
    required this.anchorJson,
    required this.state,
    required this.bottlesReturned,
    this.outcome,
    this.orderStatus,
    this.why,
    this.lastError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['event_id'] = Variable<String>(eventId);
    map['order_id'] = Variable<String>(orderId);
    map['action'] = Variable<String>(action);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || photoLocalPath != null) {
      map['photo_local_path'] = Variable<String>(photoLocalPath);
    }
    if (!nullToAbsent || photoUrl != null) {
      map['photo_url'] = Variable<String>(photoUrl);
    }
    map['photo_failures'] = Variable<int>(photoFailures);
    if (!nullToAbsent || lat != null) {
      map['lat'] = Variable<double>(lat);
    }
    if (!nullToAbsent || lng != null) {
      map['lng'] = Variable<double>(lng);
    }
    if (!nullToAbsent || gpsTimeMs != null) {
      map['gps_time_ms'] = Variable<int>(gpsTimeMs);
    }
    map['elapsed_ms'] = Variable<int>(elapsedMs);
    map['boot_count'] = Variable<int>(bootCount);
    map['anchor_json'] = Variable<String>(anchorJson);
    map['state'] = Variable<String>(state);
    map['bottles_returned'] = Variable<int>(bottlesReturned);
    if (!nullToAbsent || outcome != null) {
      map['outcome'] = Variable<String>(outcome);
    }
    if (!nullToAbsent || orderStatus != null) {
      map['order_status'] = Variable<String>(orderStatus);
    }
    if (!nullToAbsent || why != null) {
      map['why'] = Variable<String>(why);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    return map;
  }

  PendingEventsCompanion toCompanion(bool nullToAbsent) {
    return PendingEventsCompanion(
      id: Value(id),
      eventId: Value(eventId),
      orderId: Value(orderId),
      action: Value(action),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      photoLocalPath: photoLocalPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoLocalPath),
      photoUrl: photoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(photoUrl),
      photoFailures: Value(photoFailures),
      lat: lat == null && nullToAbsent ? const Value.absent() : Value(lat),
      lng: lng == null && nullToAbsent ? const Value.absent() : Value(lng),
      gpsTimeMs: gpsTimeMs == null && nullToAbsent
          ? const Value.absent()
          : Value(gpsTimeMs),
      elapsedMs: Value(elapsedMs),
      bootCount: Value(bootCount),
      anchorJson: Value(anchorJson),
      state: Value(state),
      bottlesReturned: Value(bottlesReturned),
      outcome: outcome == null && nullToAbsent
          ? const Value.absent()
          : Value(outcome),
      orderStatus: orderStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(orderStatus),
      why: why == null && nullToAbsent ? const Value.absent() : Value(why),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
    );
  }

  factory PendingEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PendingEvent(
      id: serializer.fromJson<int>(json['id']),
      eventId: serializer.fromJson<String>(json['eventId']),
      orderId: serializer.fromJson<String>(json['orderId']),
      action: serializer.fromJson<String>(json['action']),
      reason: serializer.fromJson<String?>(json['reason']),
      photoLocalPath: serializer.fromJson<String?>(json['photoLocalPath']),
      photoUrl: serializer.fromJson<String?>(json['photoUrl']),
      photoFailures: serializer.fromJson<int>(json['photoFailures']),
      lat: serializer.fromJson<double?>(json['lat']),
      lng: serializer.fromJson<double?>(json['lng']),
      gpsTimeMs: serializer.fromJson<int?>(json['gpsTimeMs']),
      elapsedMs: serializer.fromJson<int>(json['elapsedMs']),
      bootCount: serializer.fromJson<int>(json['bootCount']),
      anchorJson: serializer.fromJson<String>(json['anchorJson']),
      state: serializer.fromJson<String>(json['state']),
      bottlesReturned: serializer.fromJson<int>(json['bottlesReturned']),
      outcome: serializer.fromJson<String?>(json['outcome']),
      orderStatus: serializer.fromJson<String?>(json['orderStatus']),
      why: serializer.fromJson<String?>(json['why']),
      lastError: serializer.fromJson<String?>(json['lastError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'eventId': serializer.toJson<String>(eventId),
      'orderId': serializer.toJson<String>(orderId),
      'action': serializer.toJson<String>(action),
      'reason': serializer.toJson<String?>(reason),
      'photoLocalPath': serializer.toJson<String?>(photoLocalPath),
      'photoUrl': serializer.toJson<String?>(photoUrl),
      'photoFailures': serializer.toJson<int>(photoFailures),
      'lat': serializer.toJson<double?>(lat),
      'lng': serializer.toJson<double?>(lng),
      'gpsTimeMs': serializer.toJson<int?>(gpsTimeMs),
      'elapsedMs': serializer.toJson<int>(elapsedMs),
      'bootCount': serializer.toJson<int>(bootCount),
      'anchorJson': serializer.toJson<String>(anchorJson),
      'state': serializer.toJson<String>(state),
      'bottlesReturned': serializer.toJson<int>(bottlesReturned),
      'outcome': serializer.toJson<String?>(outcome),
      'orderStatus': serializer.toJson<String?>(orderStatus),
      'why': serializer.toJson<String?>(why),
      'lastError': serializer.toJson<String?>(lastError),
    };
  }

  PendingEvent copyWith({
    int? id,
    String? eventId,
    String? orderId,
    String? action,
    Value<String?> reason = const Value.absent(),
    Value<String?> photoLocalPath = const Value.absent(),
    Value<String?> photoUrl = const Value.absent(),
    int? photoFailures,
    Value<double?> lat = const Value.absent(),
    Value<double?> lng = const Value.absent(),
    Value<int?> gpsTimeMs = const Value.absent(),
    int? elapsedMs,
    int? bootCount,
    String? anchorJson,
    String? state,
    int? bottlesReturned,
    Value<String?> outcome = const Value.absent(),
    Value<String?> orderStatus = const Value.absent(),
    Value<String?> why = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
  }) => PendingEvent(
    id: id ?? this.id,
    eventId: eventId ?? this.eventId,
    orderId: orderId ?? this.orderId,
    action: action ?? this.action,
    reason: reason.present ? reason.value : this.reason,
    photoLocalPath: photoLocalPath.present
        ? photoLocalPath.value
        : this.photoLocalPath,
    photoUrl: photoUrl.present ? photoUrl.value : this.photoUrl,
    photoFailures: photoFailures ?? this.photoFailures,
    lat: lat.present ? lat.value : this.lat,
    lng: lng.present ? lng.value : this.lng,
    gpsTimeMs: gpsTimeMs.present ? gpsTimeMs.value : this.gpsTimeMs,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    bootCount: bootCount ?? this.bootCount,
    anchorJson: anchorJson ?? this.anchorJson,
    state: state ?? this.state,
    bottlesReturned: bottlesReturned ?? this.bottlesReturned,
    outcome: outcome.present ? outcome.value : this.outcome,
    orderStatus: orderStatus.present ? orderStatus.value : this.orderStatus,
    why: why.present ? why.value : this.why,
    lastError: lastError.present ? lastError.value : this.lastError,
  );
  PendingEvent copyWithCompanion(PendingEventsCompanion data) {
    return PendingEvent(
      id: data.id.present ? data.id.value : this.id,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      action: data.action.present ? data.action.value : this.action,
      reason: data.reason.present ? data.reason.value : this.reason,
      photoLocalPath: data.photoLocalPath.present
          ? data.photoLocalPath.value
          : this.photoLocalPath,
      photoUrl: data.photoUrl.present ? data.photoUrl.value : this.photoUrl,
      photoFailures: data.photoFailures.present
          ? data.photoFailures.value
          : this.photoFailures,
      lat: data.lat.present ? data.lat.value : this.lat,
      lng: data.lng.present ? data.lng.value : this.lng,
      gpsTimeMs: data.gpsTimeMs.present ? data.gpsTimeMs.value : this.gpsTimeMs,
      elapsedMs: data.elapsedMs.present ? data.elapsedMs.value : this.elapsedMs,
      bootCount: data.bootCount.present ? data.bootCount.value : this.bootCount,
      anchorJson: data.anchorJson.present
          ? data.anchorJson.value
          : this.anchorJson,
      state: data.state.present ? data.state.value : this.state,
      bottlesReturned: data.bottlesReturned.present
          ? data.bottlesReturned.value
          : this.bottlesReturned,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      orderStatus: data.orderStatus.present
          ? data.orderStatus.value
          : this.orderStatus,
      why: data.why.present ? data.why.value : this.why,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PendingEvent(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('orderId: $orderId, ')
          ..write('action: $action, ')
          ..write('reason: $reason, ')
          ..write('photoLocalPath: $photoLocalPath, ')
          ..write('photoUrl: $photoUrl, ')
          ..write('photoFailures: $photoFailures, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('gpsTimeMs: $gpsTimeMs, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('bootCount: $bootCount, ')
          ..write('anchorJson: $anchorJson, ')
          ..write('state: $state, ')
          ..write('bottlesReturned: $bottlesReturned, ')
          ..write('outcome: $outcome, ')
          ..write('orderStatus: $orderStatus, ')
          ..write('why: $why, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    eventId,
    orderId,
    action,
    reason,
    photoLocalPath,
    photoUrl,
    photoFailures,
    lat,
    lng,
    gpsTimeMs,
    elapsedMs,
    bootCount,
    anchorJson,
    state,
    bottlesReturned,
    outcome,
    orderStatus,
    why,
    lastError,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PendingEvent &&
          other.id == this.id &&
          other.eventId == this.eventId &&
          other.orderId == this.orderId &&
          other.action == this.action &&
          other.reason == this.reason &&
          other.photoLocalPath == this.photoLocalPath &&
          other.photoUrl == this.photoUrl &&
          other.photoFailures == this.photoFailures &&
          other.lat == this.lat &&
          other.lng == this.lng &&
          other.gpsTimeMs == this.gpsTimeMs &&
          other.elapsedMs == this.elapsedMs &&
          other.bootCount == this.bootCount &&
          other.anchorJson == this.anchorJson &&
          other.state == this.state &&
          other.bottlesReturned == this.bottlesReturned &&
          other.outcome == this.outcome &&
          other.orderStatus == this.orderStatus &&
          other.why == this.why &&
          other.lastError == this.lastError);
}

class PendingEventsCompanion extends UpdateCompanion<PendingEvent> {
  final Value<int> id;
  final Value<String> eventId;
  final Value<String> orderId;
  final Value<String> action;
  final Value<String?> reason;
  final Value<String?> photoLocalPath;
  final Value<String?> photoUrl;
  final Value<int> photoFailures;
  final Value<double?> lat;
  final Value<double?> lng;
  final Value<int?> gpsTimeMs;
  final Value<int> elapsedMs;
  final Value<int> bootCount;
  final Value<String> anchorJson;
  final Value<String> state;
  final Value<int> bottlesReturned;
  final Value<String?> outcome;
  final Value<String?> orderStatus;
  final Value<String?> why;
  final Value<String?> lastError;
  const PendingEventsCompanion({
    this.id = const Value.absent(),
    this.eventId = const Value.absent(),
    this.orderId = const Value.absent(),
    this.action = const Value.absent(),
    this.reason = const Value.absent(),
    this.photoLocalPath = const Value.absent(),
    this.photoUrl = const Value.absent(),
    this.photoFailures = const Value.absent(),
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.gpsTimeMs = const Value.absent(),
    this.elapsedMs = const Value.absent(),
    this.bootCount = const Value.absent(),
    this.anchorJson = const Value.absent(),
    this.state = const Value.absent(),
    this.bottlesReturned = const Value.absent(),
    this.outcome = const Value.absent(),
    this.orderStatus = const Value.absent(),
    this.why = const Value.absent(),
    this.lastError = const Value.absent(),
  });
  PendingEventsCompanion.insert({
    this.id = const Value.absent(),
    required String eventId,
    required String orderId,
    required String action,
    this.reason = const Value.absent(),
    this.photoLocalPath = const Value.absent(),
    this.photoUrl = const Value.absent(),
    this.photoFailures = const Value.absent(),
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.gpsTimeMs = const Value.absent(),
    required int elapsedMs,
    required int bootCount,
    required String anchorJson,
    required String state,
    this.bottlesReturned = const Value.absent(),
    this.outcome = const Value.absent(),
    this.orderStatus = const Value.absent(),
    this.why = const Value.absent(),
    this.lastError = const Value.absent(),
  }) : eventId = Value(eventId),
       orderId = Value(orderId),
       action = Value(action),
       elapsedMs = Value(elapsedMs),
       bootCount = Value(bootCount),
       anchorJson = Value(anchorJson),
       state = Value(state);
  static Insertable<PendingEvent> custom({
    Expression<int>? id,
    Expression<String>? eventId,
    Expression<String>? orderId,
    Expression<String>? action,
    Expression<String>? reason,
    Expression<String>? photoLocalPath,
    Expression<String>? photoUrl,
    Expression<int>? photoFailures,
    Expression<double>? lat,
    Expression<double>? lng,
    Expression<int>? gpsTimeMs,
    Expression<int>? elapsedMs,
    Expression<int>? bootCount,
    Expression<String>? anchorJson,
    Expression<String>? state,
    Expression<int>? bottlesReturned,
    Expression<String>? outcome,
    Expression<String>? orderStatus,
    Expression<String>? why,
    Expression<String>? lastError,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (eventId != null) 'event_id': eventId,
      if (orderId != null) 'order_id': orderId,
      if (action != null) 'action': action,
      if (reason != null) 'reason': reason,
      if (photoLocalPath != null) 'photo_local_path': photoLocalPath,
      if (photoUrl != null) 'photo_url': photoUrl,
      if (photoFailures != null) 'photo_failures': photoFailures,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (gpsTimeMs != null) 'gps_time_ms': gpsTimeMs,
      if (elapsedMs != null) 'elapsed_ms': elapsedMs,
      if (bootCount != null) 'boot_count': bootCount,
      if (anchorJson != null) 'anchor_json': anchorJson,
      if (state != null) 'state': state,
      if (bottlesReturned != null) 'bottles_returned': bottlesReturned,
      if (outcome != null) 'outcome': outcome,
      if (orderStatus != null) 'order_status': orderStatus,
      if (why != null) 'why': why,
      if (lastError != null) 'last_error': lastError,
    });
  }

  PendingEventsCompanion copyWith({
    Value<int>? id,
    Value<String>? eventId,
    Value<String>? orderId,
    Value<String>? action,
    Value<String?>? reason,
    Value<String?>? photoLocalPath,
    Value<String?>? photoUrl,
    Value<int>? photoFailures,
    Value<double?>? lat,
    Value<double?>? lng,
    Value<int?>? gpsTimeMs,
    Value<int>? elapsedMs,
    Value<int>? bootCount,
    Value<String>? anchorJson,
    Value<String>? state,
    Value<int>? bottlesReturned,
    Value<String?>? outcome,
    Value<String?>? orderStatus,
    Value<String?>? why,
    Value<String?>? lastError,
  }) {
    return PendingEventsCompanion(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      orderId: orderId ?? this.orderId,
      action: action ?? this.action,
      reason: reason ?? this.reason,
      photoLocalPath: photoLocalPath ?? this.photoLocalPath,
      photoUrl: photoUrl ?? this.photoUrl,
      photoFailures: photoFailures ?? this.photoFailures,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      gpsTimeMs: gpsTimeMs ?? this.gpsTimeMs,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      bootCount: bootCount ?? this.bootCount,
      anchorJson: anchorJson ?? this.anchorJson,
      state: state ?? this.state,
      bottlesReturned: bottlesReturned ?? this.bottlesReturned,
      outcome: outcome ?? this.outcome,
      orderStatus: orderStatus ?? this.orderStatus,
      why: why ?? this.why,
      lastError: lastError ?? this.lastError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<String>(orderId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (photoLocalPath.present) {
      map['photo_local_path'] = Variable<String>(photoLocalPath.value);
    }
    if (photoUrl.present) {
      map['photo_url'] = Variable<String>(photoUrl.value);
    }
    if (photoFailures.present) {
      map['photo_failures'] = Variable<int>(photoFailures.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lng.present) {
      map['lng'] = Variable<double>(lng.value);
    }
    if (gpsTimeMs.present) {
      map['gps_time_ms'] = Variable<int>(gpsTimeMs.value);
    }
    if (elapsedMs.present) {
      map['elapsed_ms'] = Variable<int>(elapsedMs.value);
    }
    if (bootCount.present) {
      map['boot_count'] = Variable<int>(bootCount.value);
    }
    if (anchorJson.present) {
      map['anchor_json'] = Variable<String>(anchorJson.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (bottlesReturned.present) {
      map['bottles_returned'] = Variable<int>(bottlesReturned.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(outcome.value);
    }
    if (orderStatus.present) {
      map['order_status'] = Variable<String>(orderStatus.value);
    }
    if (why.present) {
      map['why'] = Variable<String>(why.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PendingEventsCompanion(')
          ..write('id: $id, ')
          ..write('eventId: $eventId, ')
          ..write('orderId: $orderId, ')
          ..write('action: $action, ')
          ..write('reason: $reason, ')
          ..write('photoLocalPath: $photoLocalPath, ')
          ..write('photoUrl: $photoUrl, ')
          ..write('photoFailures: $photoFailures, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('gpsTimeMs: $gpsTimeMs, ')
          ..write('elapsedMs: $elapsedMs, ')
          ..write('bootCount: $bootCount, ')
          ..write('anchorJson: $anchorJson, ')
          ..write('state: $state, ')
          ..write('bottlesReturned: $bottlesReturned, ')
          ..write('outcome: $outcome, ')
          ..write('orderStatus: $orderStatus, ')
          ..write('why: $why, ')
          ..write('lastError: $lastError')
          ..write(')'))
        .toString();
  }
}

abstract class _$RiderDb extends GeneratedDatabase {
  _$RiderDb(QueryExecutor e) : super(e);
  $RiderDbManager get managers => $RiderDbManager(this);
  late final $StopsTable stops = $StopsTable(this);
  late final $ShiftsTable shifts = $ShiftsTable(this);
  late final $PendingEventsTable pendingEvents = $PendingEventsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    stops,
    shifts,
    pendingEvents,
  ];
}

typedef $$StopsTableCreateCompanionBuilder =
    StopsCompanion Function({
      required String orderId,
      required String date,
      required int stopSeq,
      required String customerName,
      required String addressText,
      Value<double?> lat,
      Value<double?> lng,
      required String instructions,
      required String itemsJson,
      required String serverStatus,
      Value<String?> reason,
      Value<int> rowid,
    });
typedef $$StopsTableUpdateCompanionBuilder =
    StopsCompanion Function({
      Value<String> orderId,
      Value<String> date,
      Value<int> stopSeq,
      Value<String> customerName,
      Value<String> addressText,
      Value<double?> lat,
      Value<double?> lng,
      Value<String> instructions,
      Value<String> itemsJson,
      Value<String> serverStatus,
      Value<String?> reason,
      Value<int> rowid,
    });

class $$StopsTableFilterComposer extends Composer<_$RiderDb, $StopsTable> {
  $$StopsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get stopSeq => $composableBuilder(
    column: $table.stopSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get addressText => $composableBuilder(
    column: $table.addressText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StopsTableOrderingComposer extends Composer<_$RiderDb, $StopsTable> {
  $$StopsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get stopSeq => $composableBuilder(
    column: $table.stopSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get addressText => $composableBuilder(
    column: $table.addressText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StopsTableAnnotationComposer extends Composer<_$RiderDb, $StopsTable> {
  $$StopsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get orderId =>
      $composableBuilder(column: $table.orderId, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<int> get stopSeq =>
      $composableBuilder(column: $table.stopSeq, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get addressText => $composableBuilder(
    column: $table.addressText,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lng =>
      $composableBuilder(column: $table.lng, builder: (column) => column);

  GeneratedColumn<String> get instructions => $composableBuilder(
    column: $table.instructions,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemsJson =>
      $composableBuilder(column: $table.itemsJson, builder: (column) => column);

  GeneratedColumn<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);
}

class $$StopsTableTableManager
    extends
        RootTableManager<
          _$RiderDb,
          $StopsTable,
          Stop,
          $$StopsTableFilterComposer,
          $$StopsTableOrderingComposer,
          $$StopsTableAnnotationComposer,
          $$StopsTableCreateCompanionBuilder,
          $$StopsTableUpdateCompanionBuilder,
          (Stop, BaseReferences<_$RiderDb, $StopsTable, Stop>),
          Stop,
          PrefetchHooks Function()
        > {
  $$StopsTableTableManager(_$RiderDb db, $StopsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StopsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StopsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StopsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> orderId = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<int> stopSeq = const Value.absent(),
                Value<String> customerName = const Value.absent(),
                Value<String> addressText = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                Value<String> instructions = const Value.absent(),
                Value<String> itemsJson = const Value.absent(),
                Value<String> serverStatus = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StopsCompanion(
                orderId: orderId,
                date: date,
                stopSeq: stopSeq,
                customerName: customerName,
                addressText: addressText,
                lat: lat,
                lng: lng,
                instructions: instructions,
                itemsJson: itemsJson,
                serverStatus: serverStatus,
                reason: reason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String orderId,
                required String date,
                required int stopSeq,
                required String customerName,
                required String addressText,
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                required String instructions,
                required String itemsJson,
                required String serverStatus,
                Value<String?> reason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StopsCompanion.insert(
                orderId: orderId,
                date: date,
                stopSeq: stopSeq,
                customerName: customerName,
                addressText: addressText,
                lat: lat,
                lng: lng,
                instructions: instructions,
                itemsJson: itemsJson,
                serverStatus: serverStatus,
                reason: reason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StopsTableProcessedTableManager =
    ProcessedTableManager<
      _$RiderDb,
      $StopsTable,
      Stop,
      $$StopsTableFilterComposer,
      $$StopsTableOrderingComposer,
      $$StopsTableAnnotationComposer,
      $$StopsTableCreateCompanionBuilder,
      $$StopsTableUpdateCompanionBuilder,
      (Stop, BaseReferences<_$RiderDb, $StopsTable, Stop>),
      Stop,
      PrefetchHooks Function()
    >;
typedef $$ShiftsTableCreateCompanionBuilder =
    ShiftsCompanion Function({
      Value<int> id,
      required String riderId,
      required String date,
      required String anchorJson,
      required String lockout,
    });
typedef $$ShiftsTableUpdateCompanionBuilder =
    ShiftsCompanion Function({
      Value<int> id,
      Value<String> riderId,
      Value<String> date,
      Value<String> anchorJson,
      Value<String> lockout,
    });

class $$ShiftsTableFilterComposer extends Composer<_$RiderDb, $ShiftsTable> {
  $$ShiftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get riderId => $composableBuilder(
    column: $table.riderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anchorJson => $composableBuilder(
    column: $table.anchorJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lockout => $composableBuilder(
    column: $table.lockout,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ShiftsTableOrderingComposer extends Composer<_$RiderDb, $ShiftsTable> {
  $$ShiftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get riderId => $composableBuilder(
    column: $table.riderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get date => $composableBuilder(
    column: $table.date,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorJson => $composableBuilder(
    column: $table.anchorJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lockout => $composableBuilder(
    column: $table.lockout,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ShiftsTableAnnotationComposer
    extends Composer<_$RiderDb, $ShiftsTable> {
  $$ShiftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get riderId =>
      $composableBuilder(column: $table.riderId, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get anchorJson => $composableBuilder(
    column: $table.anchorJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lockout =>
      $composableBuilder(column: $table.lockout, builder: (column) => column);
}

class $$ShiftsTableTableManager
    extends
        RootTableManager<
          _$RiderDb,
          $ShiftsTable,
          Shift,
          $$ShiftsTableFilterComposer,
          $$ShiftsTableOrderingComposer,
          $$ShiftsTableAnnotationComposer,
          $$ShiftsTableCreateCompanionBuilder,
          $$ShiftsTableUpdateCompanionBuilder,
          (Shift, BaseReferences<_$RiderDb, $ShiftsTable, Shift>),
          Shift,
          PrefetchHooks Function()
        > {
  $$ShiftsTableTableManager(_$RiderDb db, $ShiftsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShiftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShiftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShiftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> riderId = const Value.absent(),
                Value<String> date = const Value.absent(),
                Value<String> anchorJson = const Value.absent(),
                Value<String> lockout = const Value.absent(),
              }) => ShiftsCompanion(
                id: id,
                riderId: riderId,
                date: date,
                anchorJson: anchorJson,
                lockout: lockout,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String riderId,
                required String date,
                required String anchorJson,
                required String lockout,
              }) => ShiftsCompanion.insert(
                id: id,
                riderId: riderId,
                date: date,
                anchorJson: anchorJson,
                lockout: lockout,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ShiftsTableProcessedTableManager =
    ProcessedTableManager<
      _$RiderDb,
      $ShiftsTable,
      Shift,
      $$ShiftsTableFilterComposer,
      $$ShiftsTableOrderingComposer,
      $$ShiftsTableAnnotationComposer,
      $$ShiftsTableCreateCompanionBuilder,
      $$ShiftsTableUpdateCompanionBuilder,
      (Shift, BaseReferences<_$RiderDb, $ShiftsTable, Shift>),
      Shift,
      PrefetchHooks Function()
    >;
typedef $$PendingEventsTableCreateCompanionBuilder =
    PendingEventsCompanion Function({
      Value<int> id,
      required String eventId,
      required String orderId,
      required String action,
      Value<String?> reason,
      Value<String?> photoLocalPath,
      Value<String?> photoUrl,
      Value<int> photoFailures,
      Value<double?> lat,
      Value<double?> lng,
      Value<int?> gpsTimeMs,
      required int elapsedMs,
      required int bootCount,
      required String anchorJson,
      required String state,
      Value<int> bottlesReturned,
      Value<String?> outcome,
      Value<String?> orderStatus,
      Value<String?> why,
      Value<String?> lastError,
    });
typedef $$PendingEventsTableUpdateCompanionBuilder =
    PendingEventsCompanion Function({
      Value<int> id,
      Value<String> eventId,
      Value<String> orderId,
      Value<String> action,
      Value<String?> reason,
      Value<String?> photoLocalPath,
      Value<String?> photoUrl,
      Value<int> photoFailures,
      Value<double?> lat,
      Value<double?> lng,
      Value<int?> gpsTimeMs,
      Value<int> elapsedMs,
      Value<int> bootCount,
      Value<String> anchorJson,
      Value<String> state,
      Value<int> bottlesReturned,
      Value<String?> outcome,
      Value<String?> orderStatus,
      Value<String?> why,
      Value<String?> lastError,
    });

class $$PendingEventsTableFilterComposer
    extends Composer<_$RiderDb, $PendingEventsTable> {
  $$PendingEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoLocalPath => $composableBuilder(
    column: $table.photoLocalPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoUrl => $composableBuilder(
    column: $table.photoUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get photoFailures => $composableBuilder(
    column: $table.photoFailures,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get gpsTimeMs => $composableBuilder(
    column: $table.gpsTimeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bootCount => $composableBuilder(
    column: $table.bootCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anchorJson => $composableBuilder(
    column: $table.anchorJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bottlesReturned => $composableBuilder(
    column: $table.bottlesReturned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderStatus => $composableBuilder(
    column: $table.orderStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get why => $composableBuilder(
    column: $table.why,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PendingEventsTableOrderingComposer
    extends Composer<_$RiderDb, $PendingEventsTable> {
  $$PendingEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventId => $composableBuilder(
    column: $table.eventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderId => $composableBuilder(
    column: $table.orderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoLocalPath => $composableBuilder(
    column: $table.photoLocalPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoUrl => $composableBuilder(
    column: $table.photoUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get photoFailures => $composableBuilder(
    column: $table.photoFailures,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get gpsTimeMs => $composableBuilder(
    column: $table.gpsTimeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get elapsedMs => $composableBuilder(
    column: $table.elapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bootCount => $composableBuilder(
    column: $table.bootCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorJson => $composableBuilder(
    column: $table.anchorJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bottlesReturned => $composableBuilder(
    column: $table.bottlesReturned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderStatus => $composableBuilder(
    column: $table.orderStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get why => $composableBuilder(
    column: $table.why,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PendingEventsTableAnnotationComposer
    extends Composer<_$RiderDb, $PendingEventsTable> {
  $$PendingEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get eventId =>
      $composableBuilder(column: $table.eventId, builder: (column) => column);

  GeneratedColumn<String> get orderId =>
      $composableBuilder(column: $table.orderId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get photoLocalPath => $composableBuilder(
    column: $table.photoLocalPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoUrl =>
      $composableBuilder(column: $table.photoUrl, builder: (column) => column);

  GeneratedColumn<int> get photoFailures => $composableBuilder(
    column: $table.photoFailures,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lng =>
      $composableBuilder(column: $table.lng, builder: (column) => column);

  GeneratedColumn<int> get gpsTimeMs =>
      $composableBuilder(column: $table.gpsTimeMs, builder: (column) => column);

  GeneratedColumn<int> get elapsedMs =>
      $composableBuilder(column: $table.elapsedMs, builder: (column) => column);

  GeneratedColumn<int> get bootCount =>
      $composableBuilder(column: $table.bootCount, builder: (column) => column);

  GeneratedColumn<String> get anchorJson => $composableBuilder(
    column: $table.anchorJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get bottlesReturned => $composableBuilder(
    column: $table.bottlesReturned,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumn<String> get orderStatus => $composableBuilder(
    column: $table.orderStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get why =>
      $composableBuilder(column: $table.why, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);
}

class $$PendingEventsTableTableManager
    extends
        RootTableManager<
          _$RiderDb,
          $PendingEventsTable,
          PendingEvent,
          $$PendingEventsTableFilterComposer,
          $$PendingEventsTableOrderingComposer,
          $$PendingEventsTableAnnotationComposer,
          $$PendingEventsTableCreateCompanionBuilder,
          $$PendingEventsTableUpdateCompanionBuilder,
          (
            PendingEvent,
            BaseReferences<_$RiderDb, $PendingEventsTable, PendingEvent>,
          ),
          PendingEvent,
          PrefetchHooks Function()
        > {
  $$PendingEventsTableTableManager(_$RiderDb db, $PendingEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PendingEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PendingEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PendingEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> eventId = const Value.absent(),
                Value<String> orderId = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> photoLocalPath = const Value.absent(),
                Value<String?> photoUrl = const Value.absent(),
                Value<int> photoFailures = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                Value<int?> gpsTimeMs = const Value.absent(),
                Value<int> elapsedMs = const Value.absent(),
                Value<int> bootCount = const Value.absent(),
                Value<String> anchorJson = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> bottlesReturned = const Value.absent(),
                Value<String?> outcome = const Value.absent(),
                Value<String?> orderStatus = const Value.absent(),
                Value<String?> why = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => PendingEventsCompanion(
                id: id,
                eventId: eventId,
                orderId: orderId,
                action: action,
                reason: reason,
                photoLocalPath: photoLocalPath,
                photoUrl: photoUrl,
                photoFailures: photoFailures,
                lat: lat,
                lng: lng,
                gpsTimeMs: gpsTimeMs,
                elapsedMs: elapsedMs,
                bootCount: bootCount,
                anchorJson: anchorJson,
                state: state,
                bottlesReturned: bottlesReturned,
                outcome: outcome,
                orderStatus: orderStatus,
                why: why,
                lastError: lastError,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String eventId,
                required String orderId,
                required String action,
                Value<String?> reason = const Value.absent(),
                Value<String?> photoLocalPath = const Value.absent(),
                Value<String?> photoUrl = const Value.absent(),
                Value<int> photoFailures = const Value.absent(),
                Value<double?> lat = const Value.absent(),
                Value<double?> lng = const Value.absent(),
                Value<int?> gpsTimeMs = const Value.absent(),
                required int elapsedMs,
                required int bootCount,
                required String anchorJson,
                required String state,
                Value<int> bottlesReturned = const Value.absent(),
                Value<String?> outcome = const Value.absent(),
                Value<String?> orderStatus = const Value.absent(),
                Value<String?> why = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
              }) => PendingEventsCompanion.insert(
                id: id,
                eventId: eventId,
                orderId: orderId,
                action: action,
                reason: reason,
                photoLocalPath: photoLocalPath,
                photoUrl: photoUrl,
                photoFailures: photoFailures,
                lat: lat,
                lng: lng,
                gpsTimeMs: gpsTimeMs,
                elapsedMs: elapsedMs,
                bootCount: bootCount,
                anchorJson: anchorJson,
                state: state,
                bottlesReturned: bottlesReturned,
                outcome: outcome,
                orderStatus: orderStatus,
                why: why,
                lastError: lastError,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PendingEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$RiderDb,
      $PendingEventsTable,
      PendingEvent,
      $$PendingEventsTableFilterComposer,
      $$PendingEventsTableOrderingComposer,
      $$PendingEventsTableAnnotationComposer,
      $$PendingEventsTableCreateCompanionBuilder,
      $$PendingEventsTableUpdateCompanionBuilder,
      (
        PendingEvent,
        BaseReferences<_$RiderDb, $PendingEventsTable, PendingEvent>,
      ),
      PendingEvent,
      PrefetchHooks Function()
    >;

class $RiderDbManager {
  final _$RiderDb _db;
  $RiderDbManager(this._db);
  $$StopsTableTableManager get stops =>
      $$StopsTableTableManager(_db, _db.stops);
  $$ShiftsTableTableManager get shifts =>
      $$ShiftsTableTableManager(_db, _db.shifts);
  $$PendingEventsTableTableManager get pendingEvents =>
      $$PendingEventsTableTableManager(_db, _db.pendingEvents);
}
