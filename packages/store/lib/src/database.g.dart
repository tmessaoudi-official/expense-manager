// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $CurrencyTableTable extends CurrencyTable
    with TableInfo<$CurrencyTableTable, CurrencyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CurrencyTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    check: () => isCurrencyCode(code),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numericCodeMeta = const VerificationMeta(
    'numericCode',
  );
  @override
  late final GeneratedColumn<String> numericCode = GeneratedColumn<String>(
    'numeric_code',
    aliasedName,
    false,
    check: () => isCurrencyCode(numericCode),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _storageExponentMeta = const VerificationMeta(
    'storageExponent',
  );
  @override
  late final GeneratedColumn<int> storageExponent = GeneratedColumn<int>(
    'storage_exponent',
    aliasedName,
    false,
    check: () => storageExponent.isIn(const [0, 2, 3, 4]),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayDigitsMeta = const VerificationMeta(
    'displayDigits',
  );
  @override
  late final GeneratedColumn<int> displayDigits = GeneratedColumn<int>(
    'display_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cashDigitsMeta = const VerificationMeta(
    'cashDigits',
  );
  @override
  late final GeneratedColumn<int> cashDigits = GeneratedColumn<int>(
    'cash_digits',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cashRoundingMeta = const VerificationMeta(
    'cashRounding',
  );
  @override
  late final GeneratedColumn<int> cashRounding = GeneratedColumn<int>(
    'cash_rounding',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultSymbolMeta = const VerificationMeta(
    'defaultSymbol',
  );
  @override
  late final GeneratedColumn<String> defaultSymbol = GeneratedColumn<String>(
    'default_symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameEnMeta = const VerificationMeta('nameEn');
  @override
  late final GeneratedColumn<String> nameEn = GeneratedColumn<String>(
    'name_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameFrMeta = const VerificationMeta('nameFr');
  @override
  late final GeneratedColumn<String> nameFr = GeneratedColumn<String>(
    'name_fr',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameArMeta = const VerificationMeta('nameAr');
  @override
  late final GeneratedColumn<String> nameAr = GeneratedColumn<String>(
    'name_ar',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isAccountableMeta = const VerificationMeta(
    'isAccountable',
  );
  @override
  late final GeneratedColumn<bool> isAccountable = GeneratedColumn<bool>(
    'is_accountable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_accountable" IN (0, 1))',
    ),
  );
  static const VerificationMeta _isoListVersionMeta = const VerificationMeta(
    'isoListVersion',
  );
  @override
  late final GeneratedColumn<String> isoListVersion = GeneratedColumn<String>(
    'iso_list_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cldrVersionMeta = const VerificationMeta(
    'cldrVersion',
  );
  @override
  late final GeneratedColumn<String> cldrVersion = GeneratedColumn<String>(
    'cldr_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    code,
    numericCode,
    storageExponent,
    displayDigits,
    cashDigits,
    cashRounding,
    defaultSymbol,
    nameEn,
    nameFr,
    nameAr,
    isAccountable,
    isoListVersion,
    cldrVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'currency';
  @override
  VerificationContext validateIntegrity(
    Insertable<CurrencyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('numeric_code')) {
      context.handle(
        _numericCodeMeta,
        numericCode.isAcceptableOrUnknown(
          data['numeric_code']!,
          _numericCodeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_numericCodeMeta);
    }
    if (data.containsKey('storage_exponent')) {
      context.handle(
        _storageExponentMeta,
        storageExponent.isAcceptableOrUnknown(
          data['storage_exponent']!,
          _storageExponentMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_storageExponentMeta);
    }
    if (data.containsKey('display_digits')) {
      context.handle(
        _displayDigitsMeta,
        displayDigits.isAcceptableOrUnknown(
          data['display_digits']!,
          _displayDigitsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayDigitsMeta);
    }
    if (data.containsKey('cash_digits')) {
      context.handle(
        _cashDigitsMeta,
        cashDigits.isAcceptableOrUnknown(data['cash_digits']!, _cashDigitsMeta),
      );
    } else if (isInserting) {
      context.missing(_cashDigitsMeta);
    }
    if (data.containsKey('cash_rounding')) {
      context.handle(
        _cashRoundingMeta,
        cashRounding.isAcceptableOrUnknown(
          data['cash_rounding']!,
          _cashRoundingMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cashRoundingMeta);
    }
    if (data.containsKey('default_symbol')) {
      context.handle(
        _defaultSymbolMeta,
        defaultSymbol.isAcceptableOrUnknown(
          data['default_symbol']!,
          _defaultSymbolMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultSymbolMeta);
    }
    if (data.containsKey('name_en')) {
      context.handle(
        _nameEnMeta,
        nameEn.isAcceptableOrUnknown(data['name_en']!, _nameEnMeta),
      );
    } else if (isInserting) {
      context.missing(_nameEnMeta);
    }
    if (data.containsKey('name_fr')) {
      context.handle(
        _nameFrMeta,
        nameFr.isAcceptableOrUnknown(data['name_fr']!, _nameFrMeta),
      );
    } else if (isInserting) {
      context.missing(_nameFrMeta);
    }
    if (data.containsKey('name_ar')) {
      context.handle(
        _nameArMeta,
        nameAr.isAcceptableOrUnknown(data['name_ar']!, _nameArMeta),
      );
    } else if (isInserting) {
      context.missing(_nameArMeta);
    }
    if (data.containsKey('is_accountable')) {
      context.handle(
        _isAccountableMeta,
        isAccountable.isAcceptableOrUnknown(
          data['is_accountable']!,
          _isAccountableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isAccountableMeta);
    }
    if (data.containsKey('iso_list_version')) {
      context.handle(
        _isoListVersionMeta,
        isoListVersion.isAcceptableOrUnknown(
          data['iso_list_version']!,
          _isoListVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isoListVersionMeta);
    }
    if (data.containsKey('cldr_version')) {
      context.handle(
        _cldrVersionMeta,
        cldrVersion.isAcceptableOrUnknown(
          data['cldr_version']!,
          _cldrVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cldrVersionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  CurrencyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CurrencyRow(
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      numericCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numeric_code'],
      )!,
      storageExponent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}storage_exponent'],
      )!,
      displayDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}display_digits'],
      )!,
      cashDigits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cash_digits'],
      )!,
      cashRounding: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cash_rounding'],
      )!,
      defaultSymbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_symbol'],
      )!,
      nameEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_en'],
      )!,
      nameFr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_fr'],
      )!,
      nameAr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_ar'],
      )!,
      isAccountable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_accountable'],
      )!,
      isoListVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}iso_list_version'],
      )!,
      cldrVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cldr_version'],
      )!,
    );
  }

  @override
  $CurrencyTableTable createAlias(String alias) {
    return $CurrencyTableTable(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
}

class CurrencyRow extends DataClass implements Insertable<CurrencyRow> {
  final String code;
  final String numericCode;
  final int storageExponent;
  final int displayDigits;
  final int cashDigits;
  final int cashRounding;
  final String defaultSymbol;
  final String nameEn;
  final String nameFr;
  final String nameAr;
  final bool isAccountable;
  final String isoListVersion;
  final String cldrVersion;
  const CurrencyRow({
    required this.code,
    required this.numericCode,
    required this.storageExponent,
    required this.displayDigits,
    required this.cashDigits,
    required this.cashRounding,
    required this.defaultSymbol,
    required this.nameEn,
    required this.nameFr,
    required this.nameAr,
    required this.isAccountable,
    required this.isoListVersion,
    required this.cldrVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    map['numeric_code'] = Variable<String>(numericCode);
    map['storage_exponent'] = Variable<int>(storageExponent);
    map['display_digits'] = Variable<int>(displayDigits);
    map['cash_digits'] = Variable<int>(cashDigits);
    map['cash_rounding'] = Variable<int>(cashRounding);
    map['default_symbol'] = Variable<String>(defaultSymbol);
    map['name_en'] = Variable<String>(nameEn);
    map['name_fr'] = Variable<String>(nameFr);
    map['name_ar'] = Variable<String>(nameAr);
    map['is_accountable'] = Variable<bool>(isAccountable);
    map['iso_list_version'] = Variable<String>(isoListVersion);
    map['cldr_version'] = Variable<String>(cldrVersion);
    return map;
  }

  CurrencyTableCompanion toCompanion(bool nullToAbsent) {
    return CurrencyTableCompanion(
      code: Value(code),
      numericCode: Value(numericCode),
      storageExponent: Value(storageExponent),
      displayDigits: Value(displayDigits),
      cashDigits: Value(cashDigits),
      cashRounding: Value(cashRounding),
      defaultSymbol: Value(defaultSymbol),
      nameEn: Value(nameEn),
      nameFr: Value(nameFr),
      nameAr: Value(nameAr),
      isAccountable: Value(isAccountable),
      isoListVersion: Value(isoListVersion),
      cldrVersion: Value(cldrVersion),
    );
  }

  factory CurrencyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CurrencyRow(
      code: serializer.fromJson<String>(json['code']),
      numericCode: serializer.fromJson<String>(json['numericCode']),
      storageExponent: serializer.fromJson<int>(json['storageExponent']),
      displayDigits: serializer.fromJson<int>(json['displayDigits']),
      cashDigits: serializer.fromJson<int>(json['cashDigits']),
      cashRounding: serializer.fromJson<int>(json['cashRounding']),
      defaultSymbol: serializer.fromJson<String>(json['defaultSymbol']),
      nameEn: serializer.fromJson<String>(json['nameEn']),
      nameFr: serializer.fromJson<String>(json['nameFr']),
      nameAr: serializer.fromJson<String>(json['nameAr']),
      isAccountable: serializer.fromJson<bool>(json['isAccountable']),
      isoListVersion: serializer.fromJson<String>(json['isoListVersion']),
      cldrVersion: serializer.fromJson<String>(json['cldrVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
      'numericCode': serializer.toJson<String>(numericCode),
      'storageExponent': serializer.toJson<int>(storageExponent),
      'displayDigits': serializer.toJson<int>(displayDigits),
      'cashDigits': serializer.toJson<int>(cashDigits),
      'cashRounding': serializer.toJson<int>(cashRounding),
      'defaultSymbol': serializer.toJson<String>(defaultSymbol),
      'nameEn': serializer.toJson<String>(nameEn),
      'nameFr': serializer.toJson<String>(nameFr),
      'nameAr': serializer.toJson<String>(nameAr),
      'isAccountable': serializer.toJson<bool>(isAccountable),
      'isoListVersion': serializer.toJson<String>(isoListVersion),
      'cldrVersion': serializer.toJson<String>(cldrVersion),
    };
  }

  CurrencyRow copyWith({
    String? code,
    String? numericCode,
    int? storageExponent,
    int? displayDigits,
    int? cashDigits,
    int? cashRounding,
    String? defaultSymbol,
    String? nameEn,
    String? nameFr,
    String? nameAr,
    bool? isAccountable,
    String? isoListVersion,
    String? cldrVersion,
  }) => CurrencyRow(
    code: code ?? this.code,
    numericCode: numericCode ?? this.numericCode,
    storageExponent: storageExponent ?? this.storageExponent,
    displayDigits: displayDigits ?? this.displayDigits,
    cashDigits: cashDigits ?? this.cashDigits,
    cashRounding: cashRounding ?? this.cashRounding,
    defaultSymbol: defaultSymbol ?? this.defaultSymbol,
    nameEn: nameEn ?? this.nameEn,
    nameFr: nameFr ?? this.nameFr,
    nameAr: nameAr ?? this.nameAr,
    isAccountable: isAccountable ?? this.isAccountable,
    isoListVersion: isoListVersion ?? this.isoListVersion,
    cldrVersion: cldrVersion ?? this.cldrVersion,
  );
  CurrencyRow copyWithCompanion(CurrencyTableCompanion data) {
    return CurrencyRow(
      code: data.code.present ? data.code.value : this.code,
      numericCode: data.numericCode.present
          ? data.numericCode.value
          : this.numericCode,
      storageExponent: data.storageExponent.present
          ? data.storageExponent.value
          : this.storageExponent,
      displayDigits: data.displayDigits.present
          ? data.displayDigits.value
          : this.displayDigits,
      cashDigits: data.cashDigits.present
          ? data.cashDigits.value
          : this.cashDigits,
      cashRounding: data.cashRounding.present
          ? data.cashRounding.value
          : this.cashRounding,
      defaultSymbol: data.defaultSymbol.present
          ? data.defaultSymbol.value
          : this.defaultSymbol,
      nameEn: data.nameEn.present ? data.nameEn.value : this.nameEn,
      nameFr: data.nameFr.present ? data.nameFr.value : this.nameFr,
      nameAr: data.nameAr.present ? data.nameAr.value : this.nameAr,
      isAccountable: data.isAccountable.present
          ? data.isAccountable.value
          : this.isAccountable,
      isoListVersion: data.isoListVersion.present
          ? data.isoListVersion.value
          : this.isoListVersion,
      cldrVersion: data.cldrVersion.present
          ? data.cldrVersion.value
          : this.cldrVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CurrencyRow(')
          ..write('code: $code, ')
          ..write('numericCode: $numericCode, ')
          ..write('storageExponent: $storageExponent, ')
          ..write('displayDigits: $displayDigits, ')
          ..write('cashDigits: $cashDigits, ')
          ..write('cashRounding: $cashRounding, ')
          ..write('defaultSymbol: $defaultSymbol, ')
          ..write('nameEn: $nameEn, ')
          ..write('nameFr: $nameFr, ')
          ..write('nameAr: $nameAr, ')
          ..write('isAccountable: $isAccountable, ')
          ..write('isoListVersion: $isoListVersion, ')
          ..write('cldrVersion: $cldrVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    code,
    numericCode,
    storageExponent,
    displayDigits,
    cashDigits,
    cashRounding,
    defaultSymbol,
    nameEn,
    nameFr,
    nameAr,
    isAccountable,
    isoListVersion,
    cldrVersion,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CurrencyRow &&
          other.code == this.code &&
          other.numericCode == this.numericCode &&
          other.storageExponent == this.storageExponent &&
          other.displayDigits == this.displayDigits &&
          other.cashDigits == this.cashDigits &&
          other.cashRounding == this.cashRounding &&
          other.defaultSymbol == this.defaultSymbol &&
          other.nameEn == this.nameEn &&
          other.nameFr == this.nameFr &&
          other.nameAr == this.nameAr &&
          other.isAccountable == this.isAccountable &&
          other.isoListVersion == this.isoListVersion &&
          other.cldrVersion == this.cldrVersion);
}

class CurrencyTableCompanion extends UpdateCompanion<CurrencyRow> {
  final Value<String> code;
  final Value<String> numericCode;
  final Value<int> storageExponent;
  final Value<int> displayDigits;
  final Value<int> cashDigits;
  final Value<int> cashRounding;
  final Value<String> defaultSymbol;
  final Value<String> nameEn;
  final Value<String> nameFr;
  final Value<String> nameAr;
  final Value<bool> isAccountable;
  final Value<String> isoListVersion;
  final Value<String> cldrVersion;
  final Value<int> rowid;
  const CurrencyTableCompanion({
    this.code = const Value.absent(),
    this.numericCode = const Value.absent(),
    this.storageExponent = const Value.absent(),
    this.displayDigits = const Value.absent(),
    this.cashDigits = const Value.absent(),
    this.cashRounding = const Value.absent(),
    this.defaultSymbol = const Value.absent(),
    this.nameEn = const Value.absent(),
    this.nameFr = const Value.absent(),
    this.nameAr = const Value.absent(),
    this.isAccountable = const Value.absent(),
    this.isoListVersion = const Value.absent(),
    this.cldrVersion = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CurrencyTableCompanion.insert({
    required String code,
    required String numericCode,
    required int storageExponent,
    required int displayDigits,
    required int cashDigits,
    required int cashRounding,
    required String defaultSymbol,
    required String nameEn,
    required String nameFr,
    required String nameAr,
    required bool isAccountable,
    required String isoListVersion,
    required String cldrVersion,
    this.rowid = const Value.absent(),
  }) : code = Value(code),
       numericCode = Value(numericCode),
       storageExponent = Value(storageExponent),
       displayDigits = Value(displayDigits),
       cashDigits = Value(cashDigits),
       cashRounding = Value(cashRounding),
       defaultSymbol = Value(defaultSymbol),
       nameEn = Value(nameEn),
       nameFr = Value(nameFr),
       nameAr = Value(nameAr),
       isAccountable = Value(isAccountable),
       isoListVersion = Value(isoListVersion),
       cldrVersion = Value(cldrVersion);
  static Insertable<CurrencyRow> custom({
    Expression<String>? code,
    Expression<String>? numericCode,
    Expression<int>? storageExponent,
    Expression<int>? displayDigits,
    Expression<int>? cashDigits,
    Expression<int>? cashRounding,
    Expression<String>? defaultSymbol,
    Expression<String>? nameEn,
    Expression<String>? nameFr,
    Expression<String>? nameAr,
    Expression<bool>? isAccountable,
    Expression<String>? isoListVersion,
    Expression<String>? cldrVersion,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (numericCode != null) 'numeric_code': numericCode,
      if (storageExponent != null) 'storage_exponent': storageExponent,
      if (displayDigits != null) 'display_digits': displayDigits,
      if (cashDigits != null) 'cash_digits': cashDigits,
      if (cashRounding != null) 'cash_rounding': cashRounding,
      if (defaultSymbol != null) 'default_symbol': defaultSymbol,
      if (nameEn != null) 'name_en': nameEn,
      if (nameFr != null) 'name_fr': nameFr,
      if (nameAr != null) 'name_ar': nameAr,
      if (isAccountable != null) 'is_accountable': isAccountable,
      if (isoListVersion != null) 'iso_list_version': isoListVersion,
      if (cldrVersion != null) 'cldr_version': cldrVersion,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CurrencyTableCompanion copyWith({
    Value<String>? code,
    Value<String>? numericCode,
    Value<int>? storageExponent,
    Value<int>? displayDigits,
    Value<int>? cashDigits,
    Value<int>? cashRounding,
    Value<String>? defaultSymbol,
    Value<String>? nameEn,
    Value<String>? nameFr,
    Value<String>? nameAr,
    Value<bool>? isAccountable,
    Value<String>? isoListVersion,
    Value<String>? cldrVersion,
    Value<int>? rowid,
  }) {
    return CurrencyTableCompanion(
      code: code ?? this.code,
      numericCode: numericCode ?? this.numericCode,
      storageExponent: storageExponent ?? this.storageExponent,
      displayDigits: displayDigits ?? this.displayDigits,
      cashDigits: cashDigits ?? this.cashDigits,
      cashRounding: cashRounding ?? this.cashRounding,
      defaultSymbol: defaultSymbol ?? this.defaultSymbol,
      nameEn: nameEn ?? this.nameEn,
      nameFr: nameFr ?? this.nameFr,
      nameAr: nameAr ?? this.nameAr,
      isAccountable: isAccountable ?? this.isAccountable,
      isoListVersion: isoListVersion ?? this.isoListVersion,
      cldrVersion: cldrVersion ?? this.cldrVersion,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (numericCode.present) {
      map['numeric_code'] = Variable<String>(numericCode.value);
    }
    if (storageExponent.present) {
      map['storage_exponent'] = Variable<int>(storageExponent.value);
    }
    if (displayDigits.present) {
      map['display_digits'] = Variable<int>(displayDigits.value);
    }
    if (cashDigits.present) {
      map['cash_digits'] = Variable<int>(cashDigits.value);
    }
    if (cashRounding.present) {
      map['cash_rounding'] = Variable<int>(cashRounding.value);
    }
    if (defaultSymbol.present) {
      map['default_symbol'] = Variable<String>(defaultSymbol.value);
    }
    if (nameEn.present) {
      map['name_en'] = Variable<String>(nameEn.value);
    }
    if (nameFr.present) {
      map['name_fr'] = Variable<String>(nameFr.value);
    }
    if (nameAr.present) {
      map['name_ar'] = Variable<String>(nameAr.value);
    }
    if (isAccountable.present) {
      map['is_accountable'] = Variable<bool>(isAccountable.value);
    }
    if (isoListVersion.present) {
      map['iso_list_version'] = Variable<String>(isoListVersion.value);
    }
    if (cldrVersion.present) {
      map['cldr_version'] = Variable<String>(cldrVersion.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CurrencyTableCompanion(')
          ..write('code: $code, ')
          ..write('numericCode: $numericCode, ')
          ..write('storageExponent: $storageExponent, ')
          ..write('displayDigits: $displayDigits, ')
          ..write('cashDigits: $cashDigits, ')
          ..write('cashRounding: $cashRounding, ')
          ..write('defaultSymbol: $defaultSymbol, ')
          ..write('nameEn: $nameEn, ')
          ..write('nameFr: $nameFr, ')
          ..write('nameAr: $nameAr, ')
          ..write('isAccountable: $isAccountable, ')
          ..write('isoListVersion: $isoListVersion, ')
          ..write('cldrVersion: $cldrVersion, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CurrencyFormatTableTable extends CurrencyFormatTable
    with TableInfo<$CurrencyFormatTableTable, CurrencyFormatRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CurrencyFormatTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  @override
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
    'symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SymbolPosition, String>
  symbolPosition =
      GeneratedColumn<String>(
        'symbol_position',
        aliasedName,
        false,
        check: () => symbolPosition.isIn(const ['before', 'after']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SymbolPosition>(
        $CurrencyFormatTableTable.$convertersymbolPosition,
      );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _decimalSepMeta = const VerificationMeta(
    'decimalSep',
  );
  @override
  late final GeneratedColumn<String> decimalSep = GeneratedColumn<String>(
    'decimal_sep',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupSepMeta = const VerificationMeta(
    'groupSep',
  );
  @override
  late final GeneratedColumn<String> groupSep = GeneratedColumn<String>(
    'group_sep',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bidiMarksMeta = const VerificationMeta(
    'bidiMarks',
  );
  @override
  late final GeneratedColumn<String> bidiMarks = GeneratedColumn<String>(
    'bidi_marks',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    locale,
    currency,
    symbol,
    symbolPosition,
    pattern,
    decimalSep,
    groupSep,
    bidiMarks,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'currency_format';
  @override
  VerificationContext validateIntegrity(
    Insertable<CurrencyFormatRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('symbol')) {
      context.handle(
        _symbolMeta,
        symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta),
      );
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('decimal_sep')) {
      context.handle(
        _decimalSepMeta,
        decimalSep.isAcceptableOrUnknown(data['decimal_sep']!, _decimalSepMeta),
      );
    } else if (isInserting) {
      context.missing(_decimalSepMeta);
    }
    if (data.containsKey('group_sep')) {
      context.handle(
        _groupSepMeta,
        groupSep.isAcceptableOrUnknown(data['group_sep']!, _groupSepMeta),
      );
    } else if (isInserting) {
      context.missing(_groupSepMeta);
    }
    if (data.containsKey('bidi_marks')) {
      context.handle(
        _bidiMarksMeta,
        bidiMarks.isAcceptableOrUnknown(data['bidi_marks']!, _bidiMarksMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {locale, currency};
  @override
  CurrencyFormatRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CurrencyFormatRow(
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      symbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol'],
      )!,
      symbolPosition: $CurrencyFormatTableTable.$convertersymbolPosition
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}symbol_position'],
            )!,
          ),
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      decimalSep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decimal_sep'],
      )!,
      groupSep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_sep'],
      )!,
      bidiMarks: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bidi_marks'],
      ),
    );
  }

  @override
  $CurrencyFormatTableTable createAlias(String alias) {
    return $CurrencyFormatTableTable(attachedDatabase, alias);
  }

  static TypeConverter<SymbolPosition, String> $convertersymbolPosition =
      const EnumConverter(SymbolPosition.values);
  @override
  bool get isStrict => true;
}

class CurrencyFormatRow extends DataClass
    implements Insertable<CurrencyFormatRow> {
  final String locale;
  final String currency;
  final String symbol;
  final SymbolPosition symbolPosition;
  final String pattern;
  final String decimalSep;
  final String groupSep;
  final String? bidiMarks;
  const CurrencyFormatRow({
    required this.locale,
    required this.currency,
    required this.symbol,
    required this.symbolPosition,
    required this.pattern,
    required this.decimalSep,
    required this.groupSep,
    this.bidiMarks,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['locale'] = Variable<String>(locale);
    map['currency'] = Variable<String>(currency);
    map['symbol'] = Variable<String>(symbol);
    {
      map['symbol_position'] = Variable<String>(
        $CurrencyFormatTableTable.$convertersymbolPosition.toSql(
          symbolPosition,
        ),
      );
    }
    map['pattern'] = Variable<String>(pattern);
    map['decimal_sep'] = Variable<String>(decimalSep);
    map['group_sep'] = Variable<String>(groupSep);
    if (!nullToAbsent || bidiMarks != null) {
      map['bidi_marks'] = Variable<String>(bidiMarks);
    }
    return map;
  }

  CurrencyFormatTableCompanion toCompanion(bool nullToAbsent) {
    return CurrencyFormatTableCompanion(
      locale: Value(locale),
      currency: Value(currency),
      symbol: Value(symbol),
      symbolPosition: Value(symbolPosition),
      pattern: Value(pattern),
      decimalSep: Value(decimalSep),
      groupSep: Value(groupSep),
      bidiMarks: bidiMarks == null && nullToAbsent
          ? const Value.absent()
          : Value(bidiMarks),
    );
  }

  factory CurrencyFormatRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CurrencyFormatRow(
      locale: serializer.fromJson<String>(json['locale']),
      currency: serializer.fromJson<String>(json['currency']),
      symbol: serializer.fromJson<String>(json['symbol']),
      symbolPosition: serializer.fromJson<SymbolPosition>(
        json['symbolPosition'],
      ),
      pattern: serializer.fromJson<String>(json['pattern']),
      decimalSep: serializer.fromJson<String>(json['decimalSep']),
      groupSep: serializer.fromJson<String>(json['groupSep']),
      bidiMarks: serializer.fromJson<String?>(json['bidiMarks']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'locale': serializer.toJson<String>(locale),
      'currency': serializer.toJson<String>(currency),
      'symbol': serializer.toJson<String>(symbol),
      'symbolPosition': serializer.toJson<SymbolPosition>(symbolPosition),
      'pattern': serializer.toJson<String>(pattern),
      'decimalSep': serializer.toJson<String>(decimalSep),
      'groupSep': serializer.toJson<String>(groupSep),
      'bidiMarks': serializer.toJson<String?>(bidiMarks),
    };
  }

  CurrencyFormatRow copyWith({
    String? locale,
    String? currency,
    String? symbol,
    SymbolPosition? symbolPosition,
    String? pattern,
    String? decimalSep,
    String? groupSep,
    Value<String?> bidiMarks = const Value.absent(),
  }) => CurrencyFormatRow(
    locale: locale ?? this.locale,
    currency: currency ?? this.currency,
    symbol: symbol ?? this.symbol,
    symbolPosition: symbolPosition ?? this.symbolPosition,
    pattern: pattern ?? this.pattern,
    decimalSep: decimalSep ?? this.decimalSep,
    groupSep: groupSep ?? this.groupSep,
    bidiMarks: bidiMarks.present ? bidiMarks.value : this.bidiMarks,
  );
  CurrencyFormatRow copyWithCompanion(CurrencyFormatTableCompanion data) {
    return CurrencyFormatRow(
      locale: data.locale.present ? data.locale.value : this.locale,
      currency: data.currency.present ? data.currency.value : this.currency,
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
      symbolPosition: data.symbolPosition.present
          ? data.symbolPosition.value
          : this.symbolPosition,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      decimalSep: data.decimalSep.present
          ? data.decimalSep.value
          : this.decimalSep,
      groupSep: data.groupSep.present ? data.groupSep.value : this.groupSep,
      bidiMarks: data.bidiMarks.present ? data.bidiMarks.value : this.bidiMarks,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CurrencyFormatRow(')
          ..write('locale: $locale, ')
          ..write('currency: $currency, ')
          ..write('symbol: $symbol, ')
          ..write('symbolPosition: $symbolPosition, ')
          ..write('pattern: $pattern, ')
          ..write('decimalSep: $decimalSep, ')
          ..write('groupSep: $groupSep, ')
          ..write('bidiMarks: $bidiMarks')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    locale,
    currency,
    symbol,
    symbolPosition,
    pattern,
    decimalSep,
    groupSep,
    bidiMarks,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CurrencyFormatRow &&
          other.locale == this.locale &&
          other.currency == this.currency &&
          other.symbol == this.symbol &&
          other.symbolPosition == this.symbolPosition &&
          other.pattern == this.pattern &&
          other.decimalSep == this.decimalSep &&
          other.groupSep == this.groupSep &&
          other.bidiMarks == this.bidiMarks);
}

class CurrencyFormatTableCompanion extends UpdateCompanion<CurrencyFormatRow> {
  final Value<String> locale;
  final Value<String> currency;
  final Value<String> symbol;
  final Value<SymbolPosition> symbolPosition;
  final Value<String> pattern;
  final Value<String> decimalSep;
  final Value<String> groupSep;
  final Value<String?> bidiMarks;
  final Value<int> rowid;
  const CurrencyFormatTableCompanion({
    this.locale = const Value.absent(),
    this.currency = const Value.absent(),
    this.symbol = const Value.absent(),
    this.symbolPosition = const Value.absent(),
    this.pattern = const Value.absent(),
    this.decimalSep = const Value.absent(),
    this.groupSep = const Value.absent(),
    this.bidiMarks = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CurrencyFormatTableCompanion.insert({
    required String locale,
    required String currency,
    required String symbol,
    required SymbolPosition symbolPosition,
    required String pattern,
    required String decimalSep,
    required String groupSep,
    this.bidiMarks = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : locale = Value(locale),
       currency = Value(currency),
       symbol = Value(symbol),
       symbolPosition = Value(symbolPosition),
       pattern = Value(pattern),
       decimalSep = Value(decimalSep),
       groupSep = Value(groupSep);
  static Insertable<CurrencyFormatRow> custom({
    Expression<String>? locale,
    Expression<String>? currency,
    Expression<String>? symbol,
    Expression<String>? symbolPosition,
    Expression<String>? pattern,
    Expression<String>? decimalSep,
    Expression<String>? groupSep,
    Expression<String>? bidiMarks,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (locale != null) 'locale': locale,
      if (currency != null) 'currency': currency,
      if (symbol != null) 'symbol': symbol,
      if (symbolPosition != null) 'symbol_position': symbolPosition,
      if (pattern != null) 'pattern': pattern,
      if (decimalSep != null) 'decimal_sep': decimalSep,
      if (groupSep != null) 'group_sep': groupSep,
      if (bidiMarks != null) 'bidi_marks': bidiMarks,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CurrencyFormatTableCompanion copyWith({
    Value<String>? locale,
    Value<String>? currency,
    Value<String>? symbol,
    Value<SymbolPosition>? symbolPosition,
    Value<String>? pattern,
    Value<String>? decimalSep,
    Value<String>? groupSep,
    Value<String?>? bidiMarks,
    Value<int>? rowid,
  }) {
    return CurrencyFormatTableCompanion(
      locale: locale ?? this.locale,
      currency: currency ?? this.currency,
      symbol: symbol ?? this.symbol,
      symbolPosition: symbolPosition ?? this.symbolPosition,
      pattern: pattern ?? this.pattern,
      decimalSep: decimalSep ?? this.decimalSep,
      groupSep: groupSep ?? this.groupSep,
      bidiMarks: bidiMarks ?? this.bidiMarks,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (symbolPosition.present) {
      map['symbol_position'] = Variable<String>(
        $CurrencyFormatTableTable.$convertersymbolPosition.toSql(
          symbolPosition.value,
        ),
      );
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (decimalSep.present) {
      map['decimal_sep'] = Variable<String>(decimalSep.value);
    }
    if (groupSep.present) {
      map['group_sep'] = Variable<String>(groupSep.value);
    }
    if (bidiMarks.present) {
      map['bidi_marks'] = Variable<String>(bidiMarks.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CurrencyFormatTableCompanion(')
          ..write('locale: $locale, ')
          ..write('currency: $currency, ')
          ..write('symbol: $symbol, ')
          ..write('symbolPosition: $symbolPosition, ')
          ..write('pattern: $pattern, ')
          ..write('decimalSep: $decimalSep, ')
          ..write('groupSep: $groupSep, ')
          ..write('bidiMarks: $bidiMarks, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ParameterValueTableTable extends ParameterValueTable
    with TableInfo<$ParameterValueTableTable, ParameterValueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ParameterValueTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _countryMeta = const VerificationMeta(
    'country',
  );
  @override
  late final GeneratedColumn<String> country = GeneratedColumn<String>(
    'country',
    aliasedName,
    false,
    check: () => isCountryCode(country),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> validFrom =
      GeneratedColumn<String>(
        'valid_from',
        aliasedName,
        false,
        check: () => isDay(validFrom),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($ParameterValueTableTable.$convertervalidFrom);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> validTo =
      GeneratedColumn<String>(
        'valid_to',
        aliasedName,
        true,
        check: () => isDay(validTo),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($ParameterValueTableTable.$convertervalidTon);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceUrlMeta = const VerificationMeta(
    'sourceUrl',
  );
  @override
  late final GeneratedColumn<String> sourceUrl = GeneratedColumn<String>(
    'source_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> sourceDate =
      GeneratedColumn<String>(
        'source_date',
        aliasedName,
        true,
        check: () => isDay(sourceDate),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($ParameterValueTableTable.$convertersourceDaten);
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> lastChecked =
      GeneratedColumn<String>(
        'last_checked',
        aliasedName,
        false,
        check: () => isDay(lastChecked),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($ParameterValueTableTable.$converterlastChecked);
  @override
  List<GeneratedColumn> get $columns => [
    key,
    country,
    validFrom,
    validTo,
    value,
    unit,
    sourceUrl,
    sourceDate,
    lastChecked,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'parameter_value';
  @override
  VerificationContext validateIntegrity(
    Insertable<ParameterValueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('country')) {
      context.handle(
        _countryMeta,
        country.isAcceptableOrUnknown(data['country']!, _countryMeta),
      );
    } else if (isInserting) {
      context.missing(_countryMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('source_url')) {
      context.handle(
        _sourceUrlMeta,
        sourceUrl.isAcceptableOrUnknown(data['source_url']!, _sourceUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceUrlMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key, validFrom};
  @override
  ParameterValueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ParameterValueRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      country: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country'],
      )!,
      validFrom: $ParameterValueTableTable.$convertervalidFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}valid_from'],
        )!,
      ),
      validTo: $ParameterValueTableTable.$convertervalidTon.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}valid_to'],
        ),
      ),
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      sourceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_url'],
      )!,
      sourceDate: $ParameterValueTableTable.$convertersourceDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source_date'],
        ),
      ),
      lastChecked: $ParameterValueTableTable.$converterlastChecked.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}last_checked'],
        )!,
      ),
    );
  }

  @override
  $ParameterValueTableTable createAlias(String alias) {
    return $ParameterValueTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Day, String> $convertervalidFrom = const DayConverter();
  static TypeConverter<Day, String> $convertervalidTo = const DayConverter();
  static TypeConverter<Day?, String?> $convertervalidTon =
      NullAwareTypeConverter.wrap($convertervalidTo);
  static TypeConverter<Day, String> $convertersourceDate = const DayConverter();
  static TypeConverter<Day?, String?> $convertersourceDaten =
      NullAwareTypeConverter.wrap($convertersourceDate);
  static TypeConverter<Day, String> $converterlastChecked =
      const DayConverter();
  @override
  bool get isStrict => true;
}

class ParameterValueRow extends DataClass
    implements Insertable<ParameterValueRow> {
  final String key;
  final String country;
  final Day validFrom;
  final Day? validTo;
  final String value;
  final String unit;
  final String sourceUrl;
  final Day? sourceDate;
  final Day lastChecked;
  const ParameterValueRow({
    required this.key,
    required this.country,
    required this.validFrom,
    this.validTo,
    required this.value,
    required this.unit,
    required this.sourceUrl,
    this.sourceDate,
    required this.lastChecked,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['country'] = Variable<String>(country);
    {
      map['valid_from'] = Variable<String>(
        $ParameterValueTableTable.$convertervalidFrom.toSql(validFrom),
      );
    }
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<String>(
        $ParameterValueTableTable.$convertervalidTon.toSql(validTo),
      );
    }
    map['value'] = Variable<String>(value);
    map['unit'] = Variable<String>(unit);
    map['source_url'] = Variable<String>(sourceUrl);
    if (!nullToAbsent || sourceDate != null) {
      map['source_date'] = Variable<String>(
        $ParameterValueTableTable.$convertersourceDaten.toSql(sourceDate),
      );
    }
    {
      map['last_checked'] = Variable<String>(
        $ParameterValueTableTable.$converterlastChecked.toSql(lastChecked),
      );
    }
    return map;
  }

  ParameterValueTableCompanion toCompanion(bool nullToAbsent) {
    return ParameterValueTableCompanion(
      key: Value(key),
      country: Value(country),
      validFrom: Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
      value: Value(value),
      unit: Value(unit),
      sourceUrl: Value(sourceUrl),
      sourceDate: sourceDate == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDate),
      lastChecked: Value(lastChecked),
    );
  }

  factory ParameterValueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ParameterValueRow(
      key: serializer.fromJson<String>(json['key']),
      country: serializer.fromJson<String>(json['country']),
      validFrom: serializer.fromJson<Day>(json['validFrom']),
      validTo: serializer.fromJson<Day?>(json['validTo']),
      value: serializer.fromJson<String>(json['value']),
      unit: serializer.fromJson<String>(json['unit']),
      sourceUrl: serializer.fromJson<String>(json['sourceUrl']),
      sourceDate: serializer.fromJson<Day?>(json['sourceDate']),
      lastChecked: serializer.fromJson<Day>(json['lastChecked']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'country': serializer.toJson<String>(country),
      'validFrom': serializer.toJson<Day>(validFrom),
      'validTo': serializer.toJson<Day?>(validTo),
      'value': serializer.toJson<String>(value),
      'unit': serializer.toJson<String>(unit),
      'sourceUrl': serializer.toJson<String>(sourceUrl),
      'sourceDate': serializer.toJson<Day?>(sourceDate),
      'lastChecked': serializer.toJson<Day>(lastChecked),
    };
  }

  ParameterValueRow copyWith({
    String? key,
    String? country,
    Day? validFrom,
    Value<Day?> validTo = const Value.absent(),
    String? value,
    String? unit,
    String? sourceUrl,
    Value<Day?> sourceDate = const Value.absent(),
    Day? lastChecked,
  }) => ParameterValueRow(
    key: key ?? this.key,
    country: country ?? this.country,
    validFrom: validFrom ?? this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
    value: value ?? this.value,
    unit: unit ?? this.unit,
    sourceUrl: sourceUrl ?? this.sourceUrl,
    sourceDate: sourceDate.present ? sourceDate.value : this.sourceDate,
    lastChecked: lastChecked ?? this.lastChecked,
  );
  ParameterValueRow copyWithCompanion(ParameterValueTableCompanion data) {
    return ParameterValueRow(
      key: data.key.present ? data.key.value : this.key,
      country: data.country.present ? data.country.value : this.country,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
      value: data.value.present ? data.value.value : this.value,
      unit: data.unit.present ? data.unit.value : this.unit,
      sourceUrl: data.sourceUrl.present ? data.sourceUrl.value : this.sourceUrl,
      sourceDate: data.sourceDate.present
          ? data.sourceDate.value
          : this.sourceDate,
      lastChecked: data.lastChecked.present
          ? data.lastChecked.value
          : this.lastChecked,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ParameterValueRow(')
          ..write('key: $key, ')
          ..write('country: $country, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('sourceDate: $sourceDate, ')
          ..write('lastChecked: $lastChecked')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    key,
    country,
    validFrom,
    validTo,
    value,
    unit,
    sourceUrl,
    sourceDate,
    lastChecked,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ParameterValueRow &&
          other.key == this.key &&
          other.country == this.country &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo &&
          other.value == this.value &&
          other.unit == this.unit &&
          other.sourceUrl == this.sourceUrl &&
          other.sourceDate == this.sourceDate &&
          other.lastChecked == this.lastChecked);
}

class ParameterValueTableCompanion extends UpdateCompanion<ParameterValueRow> {
  final Value<String> key;
  final Value<String> country;
  final Value<Day> validFrom;
  final Value<Day?> validTo;
  final Value<String> value;
  final Value<String> unit;
  final Value<String> sourceUrl;
  final Value<Day?> sourceDate;
  final Value<Day> lastChecked;
  final Value<int> rowid;
  const ParameterValueTableCompanion({
    this.key = const Value.absent(),
    this.country = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
    this.value = const Value.absent(),
    this.unit = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.sourceDate = const Value.absent(),
    this.lastChecked = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ParameterValueTableCompanion.insert({
    required String key,
    required String country,
    required Day validFrom,
    this.validTo = const Value.absent(),
    required String value,
    required String unit,
    required String sourceUrl,
    this.sourceDate = const Value.absent(),
    required Day lastChecked,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       country = Value(country),
       validFrom = Value(validFrom),
       value = Value(value),
       unit = Value(unit),
       sourceUrl = Value(sourceUrl),
       lastChecked = Value(lastChecked);
  static Insertable<ParameterValueRow> custom({
    Expression<String>? key,
    Expression<String>? country,
    Expression<String>? validFrom,
    Expression<String>? validTo,
    Expression<String>? value,
    Expression<String>? unit,
    Expression<String>? sourceUrl,
    Expression<String>? sourceDate,
    Expression<String>? lastChecked,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (country != null) 'country': country,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
      if (value != null) 'value': value,
      if (unit != null) 'unit': unit,
      if (sourceUrl != null) 'source_url': sourceUrl,
      if (sourceDate != null) 'source_date': sourceDate,
      if (lastChecked != null) 'last_checked': lastChecked,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ParameterValueTableCompanion copyWith({
    Value<String>? key,
    Value<String>? country,
    Value<Day>? validFrom,
    Value<Day?>? validTo,
    Value<String>? value,
    Value<String>? unit,
    Value<String>? sourceUrl,
    Value<Day?>? sourceDate,
    Value<Day>? lastChecked,
    Value<int>? rowid,
  }) {
    return ParameterValueTableCompanion(
      key: key ?? this.key,
      country: country ?? this.country,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
      value: value ?? this.value,
      unit: unit ?? this.unit,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      sourceDate: sourceDate ?? this.sourceDate,
      lastChecked: lastChecked ?? this.lastChecked,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (country.present) {
      map['country'] = Variable<String>(country.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<String>(
        $ParameterValueTableTable.$convertervalidFrom.toSql(validFrom.value),
      );
    }
    if (validTo.present) {
      map['valid_to'] = Variable<String>(
        $ParameterValueTableTable.$convertervalidTon.toSql(validTo.value),
      );
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (sourceUrl.present) {
      map['source_url'] = Variable<String>(sourceUrl.value);
    }
    if (sourceDate.present) {
      map['source_date'] = Variable<String>(
        $ParameterValueTableTable.$convertersourceDaten.toSql(sourceDate.value),
      );
    }
    if (lastChecked.present) {
      map['last_checked'] = Variable<String>(
        $ParameterValueTableTable.$converterlastChecked.toSql(
          lastChecked.value,
        ),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ParameterValueTableCompanion(')
          ..write('key: $key, ')
          ..write('country: $country, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('value: $value, ')
          ..write('unit: $unit, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('sourceDate: $sourceDate, ')
          ..write('lastChecked: $lastChecked, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RulePackTableTable extends RulePackTable
    with TableInfo<$RulePackTableTable, RulePackRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RulePackTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _countryMeta = const VerificationMeta(
    'country',
  );
  @override
  late final GeneratedColumn<String> country = GeneratedColumn<String>(
    'country',
    aliasedName,
    false,
    check: () => isCountryCode(country),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> validFrom =
      GeneratedColumn<String>(
        'valid_from',
        aliasedName,
        false,
        check: () => isDay(validFrom),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($RulePackTableTable.$convertervalidFrom);
  static const VerificationMeta _sourceUrlMeta = const VerificationMeta(
    'sourceUrl',
  );
  @override
  late final GeneratedColumn<String> sourceUrl = GeneratedColumn<String>(
    'source_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    country,
    version,
    validFrom,
    sourceUrl,
    isEnabled,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rule_pack';
  @override
  VerificationContext validateIntegrity(
    Insertable<RulePackRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('country')) {
      context.handle(
        _countryMeta,
        country.isAcceptableOrUnknown(data['country']!, _countryMeta),
      );
    } else if (isInserting) {
      context.missing(_countryMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('source_url')) {
      context.handle(
        _sourceUrlMeta,
        sourceUrl.isAcceptableOrUnknown(data['source_url']!, _sourceUrlMeta),
      );
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    } else if (isInserting) {
      context.missing(_isEnabledMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {country, version};
  @override
  RulePackRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RulePackRow(
      country: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}country'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      validFrom: $RulePackTableTable.$convertervalidFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}valid_from'],
        )!,
      ),
      sourceUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_url'],
      ),
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
    );
  }

  @override
  $RulePackTableTable createAlias(String alias) {
    return $RulePackTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Day, String> $convertervalidFrom = const DayConverter();
  @override
  bool get isStrict => true;
}

class RulePackRow extends DataClass implements Insertable<RulePackRow> {
  final String country;
  final int version;
  final Day validFrom;
  final String? sourceUrl;
  final bool isEnabled;
  const RulePackRow({
    required this.country,
    required this.version,
    required this.validFrom,
    this.sourceUrl,
    required this.isEnabled,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['country'] = Variable<String>(country);
    map['version'] = Variable<int>(version);
    {
      map['valid_from'] = Variable<String>(
        $RulePackTableTable.$convertervalidFrom.toSql(validFrom),
      );
    }
    if (!nullToAbsent || sourceUrl != null) {
      map['source_url'] = Variable<String>(sourceUrl);
    }
    map['is_enabled'] = Variable<bool>(isEnabled);
    return map;
  }

  RulePackTableCompanion toCompanion(bool nullToAbsent) {
    return RulePackTableCompanion(
      country: Value(country),
      version: Value(version),
      validFrom: Value(validFrom),
      sourceUrl: sourceUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceUrl),
      isEnabled: Value(isEnabled),
    );
  }

  factory RulePackRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RulePackRow(
      country: serializer.fromJson<String>(json['country']),
      version: serializer.fromJson<int>(json['version']),
      validFrom: serializer.fromJson<Day>(json['validFrom']),
      sourceUrl: serializer.fromJson<String?>(json['sourceUrl']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'country': serializer.toJson<String>(country),
      'version': serializer.toJson<int>(version),
      'validFrom': serializer.toJson<Day>(validFrom),
      'sourceUrl': serializer.toJson<String?>(sourceUrl),
      'isEnabled': serializer.toJson<bool>(isEnabled),
    };
  }

  RulePackRow copyWith({
    String? country,
    int? version,
    Day? validFrom,
    Value<String?> sourceUrl = const Value.absent(),
    bool? isEnabled,
  }) => RulePackRow(
    country: country ?? this.country,
    version: version ?? this.version,
    validFrom: validFrom ?? this.validFrom,
    sourceUrl: sourceUrl.present ? sourceUrl.value : this.sourceUrl,
    isEnabled: isEnabled ?? this.isEnabled,
  );
  RulePackRow copyWithCompanion(RulePackTableCompanion data) {
    return RulePackRow(
      country: data.country.present ? data.country.value : this.country,
      version: data.version.present ? data.version.value : this.version,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      sourceUrl: data.sourceUrl.present ? data.sourceUrl.value : this.sourceUrl,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RulePackRow(')
          ..write('country: $country, ')
          ..write('version: $version, ')
          ..write('validFrom: $validFrom, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('isEnabled: $isEnabled')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(country, version, validFrom, sourceUrl, isEnabled);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RulePackRow &&
          other.country == this.country &&
          other.version == this.version &&
          other.validFrom == this.validFrom &&
          other.sourceUrl == this.sourceUrl &&
          other.isEnabled == this.isEnabled);
}

class RulePackTableCompanion extends UpdateCompanion<RulePackRow> {
  final Value<String> country;
  final Value<int> version;
  final Value<Day> validFrom;
  final Value<String?> sourceUrl;
  final Value<bool> isEnabled;
  final Value<int> rowid;
  const RulePackTableCompanion({
    this.country = const Value.absent(),
    this.version = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.sourceUrl = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RulePackTableCompanion.insert({
    required String country,
    required int version,
    required Day validFrom,
    this.sourceUrl = const Value.absent(),
    required bool isEnabled,
    this.rowid = const Value.absent(),
  }) : country = Value(country),
       version = Value(version),
       validFrom = Value(validFrom),
       isEnabled = Value(isEnabled);
  static Insertable<RulePackRow> custom({
    Expression<String>? country,
    Expression<int>? version,
    Expression<String>? validFrom,
    Expression<String>? sourceUrl,
    Expression<bool>? isEnabled,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (country != null) 'country': country,
      if (version != null) 'version': version,
      if (validFrom != null) 'valid_from': validFrom,
      if (sourceUrl != null) 'source_url': sourceUrl,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RulePackTableCompanion copyWith({
    Value<String>? country,
    Value<int>? version,
    Value<Day>? validFrom,
    Value<String?>? sourceUrl,
    Value<bool>? isEnabled,
    Value<int>? rowid,
  }) {
    return RulePackTableCompanion(
      country: country ?? this.country,
      version: version ?? this.version,
      validFrom: validFrom ?? this.validFrom,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      isEnabled: isEnabled ?? this.isEnabled,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (country.present) {
      map['country'] = Variable<String>(country.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<String>(
        $RulePackTableTable.$convertervalidFrom.toSql(validFrom.value),
      );
    }
    if (sourceUrl.present) {
      map['source_url'] = Variable<String>(sourceUrl.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RulePackTableCompanion(')
          ..write('country: $country, ')
          ..write('version: $version, ')
          ..write('validFrom: $validFrom, ')
          ..write('sourceUrl: $sourceUrl, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HouseholdTableTable extends HouseholdTable
    with TableInfo<$HouseholdTableTable, HouseholdRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HouseholdTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($HouseholdTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($HouseholdTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($HouseholdTableTable.$converterdeletedAtn);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'household';
  @override
  VerificationContext validateIntegrity(
    Insertable<HouseholdRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HouseholdRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HouseholdRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $HouseholdTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $HouseholdTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $HouseholdTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $HouseholdTableTable createAlias(String alias) {
    return $HouseholdTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class HouseholdRow extends DataClass implements Insertable<HouseholdRow> {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String name;
  const HouseholdRow({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $HouseholdTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $HouseholdTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $HouseholdTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['name'] = Variable<String>(name);
    return map;
  }

  HouseholdTableCompanion toCompanion(bool nullToAbsent) {
    return HouseholdTableCompanion(
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
    );
  }

  factory HouseholdRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HouseholdRow(
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'name': serializer.toJson<String>(name),
    };
  }

  HouseholdRow copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? name,
  }) => HouseholdRow(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
  );
  HouseholdRow copyWithCompanion(HouseholdTableCompanion data) {
    return HouseholdRow(
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdRow(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, createdAt, updatedAt, deletedAt, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HouseholdRow &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name);
}

class HouseholdTableCompanion extends UpdateCompanion<HouseholdRow> {
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> name;
  final Value<int> rowid;
  const HouseholdTableCompanion({
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HouseholdTableCompanion.insert({
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       name = Value(name);
  static Insertable<HouseholdRow> custom({
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HouseholdTableCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return HouseholdTableCompanion(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $HouseholdTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $HouseholdTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $HouseholdTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HouseholdTableCompanion(')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MemberTableTable extends MemberTable
    with TableInfo<$MemberTableTable, MemberRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MemberTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MemberTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MemberTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($MemberTableTable.$converterdeletedAtn);
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MemberRole, String> role =
      GeneratedColumn<String>(
        'role',
        aliasedName,
        false,
        check: () => role.isIn(const ['owner', 'member', 'viewer']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<MemberRole>($MemberTableTable.$converterrole);
  static const VerificationMeta _localeMeta = const VerificationMeta('locale');
  @override
  late final GeneratedColumn<String> locale = GeneratedColumn<String>(
    'locale',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _homeCurrencyMeta = const VerificationMeta(
    'homeCurrency',
  );
  @override
  late final GeneratedColumn<String> homeCurrency = GeneratedColumn<String>(
    'home_currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _reportingCurrencyMeta = const VerificationMeta(
    'reportingCurrency',
  );
  @override
  late final GeneratedColumn<String> reportingCurrency =
      GeneratedColumn<String>(
        'reporting_currency',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES currency (code)',
        ),
      );
  @override
  late final GeneratedColumnWithTypeConverter<DigitsStyle, String> digitsStyle =
      GeneratedColumn<String>(
        'digits_style',
        aliasedName,
        false,
        check: () => digitsStyle.isIn(const ['latin', 'arabic_indic']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<DigitsStyle>($MemberTableTable.$converterdigitsStyle);
  static const VerificationMeta _weekStartMeta = const VerificationMeta(
    'weekStart',
  );
  @override
  late final GeneratedColumn<int> weekStart = GeneratedColumn<int>(
    'week_start',
    aliasedName,
    false,
    check: () => ComparableExpr(weekStart).isBetweenValues(1, 7),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentCountryMeta = const VerificationMeta(
    'currentCountry',
  );
  @override
  late final GeneratedColumn<String> currentCountry = GeneratedColumn<String>(
    'current_country',
    aliasedName,
    false,
    check: () => isCountryCode(currentCountry),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    displayName,
    role,
    locale,
    homeCurrency,
    reportingCurrency,
    digitsStyle,
    weekStart,
    currentCountry,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'member';
  @override
  VerificationContext validateIntegrity(
    Insertable<MemberRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('locale')) {
      context.handle(
        _localeMeta,
        locale.isAcceptableOrUnknown(data['locale']!, _localeMeta),
      );
    } else if (isInserting) {
      context.missing(_localeMeta);
    }
    if (data.containsKey('home_currency')) {
      context.handle(
        _homeCurrencyMeta,
        homeCurrency.isAcceptableOrUnknown(
          data['home_currency']!,
          _homeCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_homeCurrencyMeta);
    }
    if (data.containsKey('reporting_currency')) {
      context.handle(
        _reportingCurrencyMeta,
        reportingCurrency.isAcceptableOrUnknown(
          data['reporting_currency']!,
          _reportingCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reportingCurrencyMeta);
    }
    if (data.containsKey('week_start')) {
      context.handle(
        _weekStartMeta,
        weekStart.isAcceptableOrUnknown(data['week_start']!, _weekStartMeta),
      );
    } else if (isInserting) {
      context.missing(_weekStartMeta);
    }
    if (data.containsKey('current_country')) {
      context.handle(
        _currentCountryMeta,
        currentCountry.isAcceptableOrUnknown(
          data['current_country']!,
          _currentCountryMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_currentCountryMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MemberRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MemberRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $MemberTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $MemberTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $MemberTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      role: $MemberTableTable.$converterrole.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}role'],
        )!,
      ),
      locale: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}locale'],
      )!,
      homeCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}home_currency'],
      )!,
      reportingCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reporting_currency'],
      )!,
      digitsStyle: $MemberTableTable.$converterdigitsStyle.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}digits_style'],
        )!,
      ),
      weekStart: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}week_start'],
      )!,
      currentCountry: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}current_country'],
      )!,
    );
  }

  @override
  $MemberTableTable createAlias(String alias) {
    return $MemberTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<MemberRole, String> $converterrole = const EnumConverter(
    MemberRole.values,
  );
  static TypeConverter<DigitsStyle, String> $converterdigitsStyle =
      const EnumConverter(DigitsStyle.values);
  @override
  bool get isStrict => true;
}

class MemberRow extends DataClass implements Insertable<MemberRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String displayName;
  final MemberRole role;
  final String locale;
  final String homeCurrency;
  final String reportingCurrency;
  final DigitsStyle digitsStyle;
  final int weekStart;
  final String currentCountry;
  const MemberRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.displayName,
    required this.role,
    required this.locale,
    required this.homeCurrency,
    required this.reportingCurrency,
    required this.digitsStyle,
    required this.weekStart,
    required this.currentCountry,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $MemberTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $MemberTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $MemberTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['display_name'] = Variable<String>(displayName);
    {
      map['role'] = Variable<String>(
        $MemberTableTable.$converterrole.toSql(role),
      );
    }
    map['locale'] = Variable<String>(locale);
    map['home_currency'] = Variable<String>(homeCurrency);
    map['reporting_currency'] = Variable<String>(reportingCurrency);
    {
      map['digits_style'] = Variable<String>(
        $MemberTableTable.$converterdigitsStyle.toSql(digitsStyle),
      );
    }
    map['week_start'] = Variable<int>(weekStart);
    map['current_country'] = Variable<String>(currentCountry);
    return map;
  }

  MemberTableCompanion toCompanion(bool nullToAbsent) {
    return MemberTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      displayName: Value(displayName),
      role: Value(role),
      locale: Value(locale),
      homeCurrency: Value(homeCurrency),
      reportingCurrency: Value(reportingCurrency),
      digitsStyle: Value(digitsStyle),
      weekStart: Value(weekStart),
      currentCountry: Value(currentCountry),
    );
  }

  factory MemberRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MemberRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      displayName: serializer.fromJson<String>(json['displayName']),
      role: serializer.fromJson<MemberRole>(json['role']),
      locale: serializer.fromJson<String>(json['locale']),
      homeCurrency: serializer.fromJson<String>(json['homeCurrency']),
      reportingCurrency: serializer.fromJson<String>(json['reportingCurrency']),
      digitsStyle: serializer.fromJson<DigitsStyle>(json['digitsStyle']),
      weekStart: serializer.fromJson<int>(json['weekStart']),
      currentCountry: serializer.fromJson<String>(json['currentCountry']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'displayName': serializer.toJson<String>(displayName),
      'role': serializer.toJson<MemberRole>(role),
      'locale': serializer.toJson<String>(locale),
      'homeCurrency': serializer.toJson<String>(homeCurrency),
      'reportingCurrency': serializer.toJson<String>(reportingCurrency),
      'digitsStyle': serializer.toJson<DigitsStyle>(digitsStyle),
      'weekStart': serializer.toJson<int>(weekStart),
      'currentCountry': serializer.toJson<String>(currentCountry),
    };
  }

  MemberRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? displayName,
    MemberRole? role,
    String? locale,
    String? homeCurrency,
    String? reportingCurrency,
    DigitsStyle? digitsStyle,
    int? weekStart,
    String? currentCountry,
  }) => MemberRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    locale: locale ?? this.locale,
    homeCurrency: homeCurrency ?? this.homeCurrency,
    reportingCurrency: reportingCurrency ?? this.reportingCurrency,
    digitsStyle: digitsStyle ?? this.digitsStyle,
    weekStart: weekStart ?? this.weekStart,
    currentCountry: currentCountry ?? this.currentCountry,
  );
  MemberRow copyWithCompanion(MemberTableCompanion data) {
    return MemberRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      role: data.role.present ? data.role.value : this.role,
      locale: data.locale.present ? data.locale.value : this.locale,
      homeCurrency: data.homeCurrency.present
          ? data.homeCurrency.value
          : this.homeCurrency,
      reportingCurrency: data.reportingCurrency.present
          ? data.reportingCurrency.value
          : this.reportingCurrency,
      digitsStyle: data.digitsStyle.present
          ? data.digitsStyle.value
          : this.digitsStyle,
      weekStart: data.weekStart.present ? data.weekStart.value : this.weekStart,
      currentCountry: data.currentCountry.present
          ? data.currentCountry.value
          : this.currentCountry,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MemberRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('locale: $locale, ')
          ..write('homeCurrency: $homeCurrency, ')
          ..write('reportingCurrency: $reportingCurrency, ')
          ..write('digitsStyle: $digitsStyle, ')
          ..write('weekStart: $weekStart, ')
          ..write('currentCountry: $currentCountry')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    displayName,
    role,
    locale,
    homeCurrency,
    reportingCurrency,
    digitsStyle,
    weekStart,
    currentCountry,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MemberRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.displayName == this.displayName &&
          other.role == this.role &&
          other.locale == this.locale &&
          other.homeCurrency == this.homeCurrency &&
          other.reportingCurrency == this.reportingCurrency &&
          other.digitsStyle == this.digitsStyle &&
          other.weekStart == this.weekStart &&
          other.currentCountry == this.currentCountry);
}

class MemberTableCompanion extends UpdateCompanion<MemberRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> displayName;
  final Value<MemberRole> role;
  final Value<String> locale;
  final Value<String> homeCurrency;
  final Value<String> reportingCurrency;
  final Value<DigitsStyle> digitsStyle;
  final Value<int> weekStart;
  final Value<String> currentCountry;
  final Value<int> rowid;
  const MemberTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.displayName = const Value.absent(),
    this.role = const Value.absent(),
    this.locale = const Value.absent(),
    this.homeCurrency = const Value.absent(),
    this.reportingCurrency = const Value.absent(),
    this.digitsStyle = const Value.absent(),
    this.weekStart = const Value.absent(),
    this.currentCountry = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MemberTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String displayName,
    required MemberRole role,
    required String locale,
    required String homeCurrency,
    required String reportingCurrency,
    required DigitsStyle digitsStyle,
    required int weekStart,
    required String currentCountry,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       displayName = Value(displayName),
       role = Value(role),
       locale = Value(locale),
       homeCurrency = Value(homeCurrency),
       reportingCurrency = Value(reportingCurrency),
       digitsStyle = Value(digitsStyle),
       weekStart = Value(weekStart),
       currentCountry = Value(currentCountry);
  static Insertable<MemberRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? displayName,
    Expression<String>? role,
    Expression<String>? locale,
    Expression<String>? homeCurrency,
    Expression<String>? reportingCurrency,
    Expression<String>? digitsStyle,
    Expression<int>? weekStart,
    Expression<String>? currentCountry,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (displayName != null) 'display_name': displayName,
      if (role != null) 'role': role,
      if (locale != null) 'locale': locale,
      if (homeCurrency != null) 'home_currency': homeCurrency,
      if (reportingCurrency != null) 'reporting_currency': reportingCurrency,
      if (digitsStyle != null) 'digits_style': digitsStyle,
      if (weekStart != null) 'week_start': weekStart,
      if (currentCountry != null) 'current_country': currentCountry,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MemberTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? displayName,
    Value<MemberRole>? role,
    Value<String>? locale,
    Value<String>? homeCurrency,
    Value<String>? reportingCurrency,
    Value<DigitsStyle>? digitsStyle,
    Value<int>? weekStart,
    Value<String>? currentCountry,
    Value<int>? rowid,
  }) {
    return MemberTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      locale: locale ?? this.locale,
      homeCurrency: homeCurrency ?? this.homeCurrency,
      reportingCurrency: reportingCurrency ?? this.reportingCurrency,
      digitsStyle: digitsStyle ?? this.digitsStyle,
      weekStart: weekStart ?? this.weekStart,
      currentCountry: currentCountry ?? this.currentCountry,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $MemberTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $MemberTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $MemberTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(
        $MemberTableTable.$converterrole.toSql(role.value),
      );
    }
    if (locale.present) {
      map['locale'] = Variable<String>(locale.value);
    }
    if (homeCurrency.present) {
      map['home_currency'] = Variable<String>(homeCurrency.value);
    }
    if (reportingCurrency.present) {
      map['reporting_currency'] = Variable<String>(reportingCurrency.value);
    }
    if (digitsStyle.present) {
      map['digits_style'] = Variable<String>(
        $MemberTableTable.$converterdigitsStyle.toSql(digitsStyle.value),
      );
    }
    if (weekStart.present) {
      map['week_start'] = Variable<int>(weekStart.value);
    }
    if (currentCountry.present) {
      map['current_country'] = Variable<String>(currentCountry.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MemberTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('displayName: $displayName, ')
          ..write('role: $role, ')
          ..write('locale: $locale, ')
          ..write('homeCurrency: $homeCurrency, ')
          ..write('reportingCurrency: $reportingCurrency, ')
          ..write('digitsStyle: $digitsStyle, ')
          ..write('weekStart: $weekStart, ')
          ..write('currentCountry: $currentCountry, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingTableTable extends SettingTable
    with TableInfo<$SettingTableTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SettingTableTable.$converterupdatedAt);
  @override
  List<GeneratedColumn> get $columns => [key, value, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'setting';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: $SettingTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
    );
  }

  @override
  $SettingTableTable createAlias(String alias) {
    return $SettingTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  @override
  bool get isStrict => true;
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  final DateTime updatedAt;
  const SettingRow({
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    {
      map['updated_at'] = Variable<int>(
        $SettingTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    return map;
  }

  SettingTableCompanion toCompanion(bool nullToAbsent) {
    return SettingTableCompanion(
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SettingRow copyWith({String? key, String? value, DateTime? updatedAt}) =>
      SettingRow(
        key: key ?? this.key,
        value: value ?? this.value,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  SettingRow copyWithCompanion(SettingTableCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class SettingTableCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SettingTableCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingTableCompanion.insert({
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingTableCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SettingTableCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SettingTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingTableCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PocketSettingTableTable extends PocketSettingTable
    with TableInfo<$PocketSettingTableTable, PocketSettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PocketSettingTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PocketSettingTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PocketSettingTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PocketSettingTableTable.$converterdeletedAtn);
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _bufferMinorMeta = const VerificationMeta(
    'bufferMinor',
  );
  @override
  late final GeneratedColumn<int> bufferMinor = GeneratedColumn<int>(
    'buffer_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isHiddenMeta = const VerificationMeta(
    'isHidden',
  );
  @override
  late final GeneratedColumn<bool> isHidden = GeneratedColumn<bool>(
    'is_hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_hidden" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    currency,
    bufferMinor,
    sortOrder,
    isHidden,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pocket_setting';
  @override
  VerificationContext validateIntegrity(
    Insertable<PocketSettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('buffer_minor')) {
      context.handle(
        _bufferMinorMeta,
        bufferMinor.isAcceptableOrUnknown(
          data['buffer_minor']!,
          _bufferMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_bufferMinorMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('is_hidden')) {
      context.handle(
        _isHiddenMeta,
        isHidden.isAcceptableOrUnknown(data['is_hidden']!, _isHiddenMeta),
      );
    } else if (isInserting) {
      context.missing(_isHiddenMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {householdId, currency},
  ];
  @override
  PocketSettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PocketSettingRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $PocketSettingTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $PocketSettingTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $PocketSettingTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      bufferMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}buffer_minor'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      isHidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_hidden'],
      )!,
    );
  }

  @override
  $PocketSettingTableTable createAlias(String alias) {
    return $PocketSettingTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class PocketSettingRow extends DataClass
    implements Insertable<PocketSettingRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String currency;
  final int bufferMinor;
  final int sortOrder;
  final bool isHidden;
  const PocketSettingRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.currency,
    required this.bufferMinor,
    required this.sortOrder,
    required this.isHidden,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $PocketSettingTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $PocketSettingTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $PocketSettingTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['currency'] = Variable<String>(currency);
    map['buffer_minor'] = Variable<int>(bufferMinor);
    map['sort_order'] = Variable<int>(sortOrder);
    map['is_hidden'] = Variable<bool>(isHidden);
    return map;
  }

  PocketSettingTableCompanion toCompanion(bool nullToAbsent) {
    return PocketSettingTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      currency: Value(currency),
      bufferMinor: Value(bufferMinor),
      sortOrder: Value(sortOrder),
      isHidden: Value(isHidden),
    );
  }

  factory PocketSettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PocketSettingRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      currency: serializer.fromJson<String>(json['currency']),
      bufferMinor: serializer.fromJson<int>(json['bufferMinor']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      isHidden: serializer.fromJson<bool>(json['isHidden']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'currency': serializer.toJson<String>(currency),
      'bufferMinor': serializer.toJson<int>(bufferMinor),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'isHidden': serializer.toJson<bool>(isHidden),
    };
  }

  PocketSettingRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? currency,
    int? bufferMinor,
    int? sortOrder,
    bool? isHidden,
  }) => PocketSettingRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    currency: currency ?? this.currency,
    bufferMinor: bufferMinor ?? this.bufferMinor,
    sortOrder: sortOrder ?? this.sortOrder,
    isHidden: isHidden ?? this.isHidden,
  );
  PocketSettingRow copyWithCompanion(PocketSettingTableCompanion data) {
    return PocketSettingRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      currency: data.currency.present ? data.currency.value : this.currency,
      bufferMinor: data.bufferMinor.present
          ? data.bufferMinor.value
          : this.bufferMinor,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      isHidden: data.isHidden.present ? data.isHidden.value : this.isHidden,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PocketSettingRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('currency: $currency, ')
          ..write('bufferMinor: $bufferMinor, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isHidden: $isHidden')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    currency,
    bufferMinor,
    sortOrder,
    isHidden,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PocketSettingRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.currency == this.currency &&
          other.bufferMinor == this.bufferMinor &&
          other.sortOrder == this.sortOrder &&
          other.isHidden == this.isHidden);
}

class PocketSettingTableCompanion extends UpdateCompanion<PocketSettingRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> currency;
  final Value<int> bufferMinor;
  final Value<int> sortOrder;
  final Value<bool> isHidden;
  final Value<int> rowid;
  const PocketSettingTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.currency = const Value.absent(),
    this.bufferMinor = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.isHidden = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PocketSettingTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String currency,
    required int bufferMinor,
    required int sortOrder,
    required bool isHidden,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       currency = Value(currency),
       bufferMinor = Value(bufferMinor),
       sortOrder = Value(sortOrder),
       isHidden = Value(isHidden);
  static Insertable<PocketSettingRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? currency,
    Expression<int>? bufferMinor,
    Expression<int>? sortOrder,
    Expression<bool>? isHidden,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (currency != null) 'currency': currency,
      if (bufferMinor != null) 'buffer_minor': bufferMinor,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (isHidden != null) 'is_hidden': isHidden,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PocketSettingTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? currency,
    Value<int>? bufferMinor,
    Value<int>? sortOrder,
    Value<bool>? isHidden,
    Value<int>? rowid,
  }) {
    return PocketSettingTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      currency: currency ?? this.currency,
      bufferMinor: bufferMinor ?? this.bufferMinor,
      sortOrder: sortOrder ?? this.sortOrder,
      isHidden: isHidden ?? this.isHidden,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $PocketSettingTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $PocketSettingTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $PocketSettingTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (bufferMinor.present) {
      map['buffer_minor'] = Variable<int>(bufferMinor.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (isHidden.present) {
      map['is_hidden'] = Variable<bool>(isHidden.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PocketSettingTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('currency: $currency, ')
          ..write('bufferMinor: $bufferMinor, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('isHidden: $isHidden, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AccountTableTable extends AccountTable
    with TableInfo<$AccountTableTable, AccountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AccountTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($AccountTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($AccountTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($AccountTableTable.$converterdeletedAtn);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AccountType, String> type =
      GeneratedColumn<String>(
        'type',
        aliasedName,
        false,
        check: () => type.isIn(const [
          'cash',
          'current',
          'savings',
          'card',
          'wallet',
          'loan',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AccountType>($AccountTableTable.$convertertype);
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _jurisdictionMeta = const VerificationMeta(
    'jurisdiction',
  );
  @override
  late final GeneratedColumn<String> jurisdiction = GeneratedColumn<String>(
    'jurisdiction',
    aliasedName,
    false,
    check: () => isCountryCode(jurisdiction),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Convertibility, String>
  convertibility = GeneratedColumn<String>(
    'convertibility',
    aliasedName,
    false,
    check: () => convertibility.isIn(const [
      'convertible',
      'local_only',
      'blocked',
      'unknown',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<Convertibility>($AccountTableTable.$converterconvertibility);
  static const VerificationMeta _openingBalanceMinorMeta =
      const VerificationMeta('openingBalanceMinor');
  @override
  late final GeneratedColumn<int> openingBalanceMinor = GeneratedColumn<int>(
    'opening_balance_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isOpeningKnownMeta = const VerificationMeta(
    'isOpeningKnown',
  );
  @override
  late final GeneratedColumn<bool> isOpeningKnown = GeneratedColumn<bool>(
    'is_opening_known',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_opening_known" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> openingDate =
      GeneratedColumn<String>(
        'opening_date',
        aliasedName,
        false,
        check: () => isDay(openingDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($AccountTableTable.$converteropeningDate);
  static const VerificationMeta _isOnBudgetMeta = const VerificationMeta(
    'isOnBudget',
  );
  @override
  late final GeneratedColumn<bool> isOnBudget = GeneratedColumn<bool>(
    'is_on_budget',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_on_budget" IN (0, 1))',
    ),
  );
  static const VerificationMeta _isZakatCountedMeta = const VerificationMeta(
    'isZakatCounted',
  );
  @override
  late final GeneratedColumn<bool> isZakatCounted = GeneratedColumn<bool>(
    'is_zakat_counted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_zakat_counted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _institutionNameMeta = const VerificationMeta(
    'institutionName',
  );
  @override
  late final GeneratedColumn<String> institutionName = GeneratedColumn<String>(
    'institution_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownerNameMeta = const VerificationMeta(
    'ownerName',
  );
  @override
  late final GeneratedColumn<String> ownerName = GeneratedColumn<String>(
    'owner_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayMostMinorMeta = const VerificationMeta(
    'dayMostMinor',
  );
  @override
  late final GeneratedColumn<int> dayMostMinor = GeneratedColumn<int>(
    'day_most_minor',
    aliasedName,
    true,
    check: () => ComparableExpr(dayMostMinor).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _closedWeekdaysMeta = const VerificationMeta(
    'closedWeekdays',
  );
  @override
  late final GeneratedColumn<int> closedWeekdays = GeneratedColumn<int>(
    'closed_weekdays',
    aliasedName,
    false,
    check: () => ComparableExpr(closedWeekdays).isBetweenValues(0, 127),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _holidaysOfMeta = const VerificationMeta(
    'holidaysOf',
  );
  @override
  late final GeneratedColumn<String> holidaysOf = GeneratedColumn<String>(
    'holidays_of',
    aliasedName,
    true,
    check: () => isCountryCode(holidaysOf),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BeyondLimit?, String> beyond =
      GeneratedColumn<String>(
        'beyond',
        aliasedName,
        true,
        check: () => beyond.isIn(const ['stop', 'rest']),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<BeyondLimit?>($AccountTableTable.$converterbeyondn);
  static const VerificationMeta _restAccountIdMeta = const VerificationMeta(
    'restAccountId',
  );
  @override
  late final GeneratedColumn<String> restAccountId = GeneratedColumn<String>(
    'rest_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  static const VerificationMeta _onlyAtMeta = const VerificationMeta('onlyAt');
  @override
  late final GeneratedColumn<String> onlyAt = GeneratedColumn<String>(
    'only_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> openingExpiresOn =
      GeneratedColumn<String>(
        'opening_expires_on',
        aliasedName,
        true,
        check: () => isDay(openingExpiresOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($AccountTableTable.$converteropeningExpiresOnn);
  static const VerificationMeta _expiryUnitMeta = const VerificationMeta(
    'expiryUnit',
  );
  @override
  late final GeneratedColumn<String> expiryUnit = GeneratedColumn<String>(
    'expiry_unit',
    aliasedName,
    true,
    check: () => expiryUnit.isIn(const ['date', 'day', 'month', 'year']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiryCountMeta = const VerificationMeta(
    'expiryCount',
  );
  @override
  late final GeneratedColumn<int> expiryCount = GeneratedColumn<int>(
    'expiry_count',
    aliasedName,
    true,
    check: () => ComparableExpr(expiryCount).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiryOnMeta = const VerificationMeta(
    'expiryOn',
  );
  @override
  late final GeneratedColumn<String> expiryOn = GeneratedColumn<String>(
    'expiry_on',
    aliasedName,
    true,
    check: () => StringExpressionOperators(expiryOn).like('__-__'),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _captureSenderKeyMeta = const VerificationMeta(
    'captureSenderKey',
  );
  @override
  late final GeneratedColumn<String> captureSenderKey = GeneratedColumn<String>(
    'capture_sender_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
    'colour',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> lastReconciledOn =
      GeneratedColumn<String>(
        'last_reconciled_on',
        aliasedName,
        true,
        check: () => isDay(lastReconciledOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($AccountTableTable.$converterlastReconciledOnn);
  static const VerificationMeta _lastReconciledBalanceMinorMeta =
      const VerificationMeta('lastReconciledBalanceMinor');
  @override
  late final GeneratedColumn<int> lastReconciledBalanceMinor =
      GeneratedColumn<int>(
        'last_reconciled_balance_minor',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> archivedAt =
      GeneratedColumn<int>(
        'archived_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($AccountTableTable.$converterarchivedAtn);
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
    type,
    currency,
    jurisdiction,
    convertibility,
    openingBalanceMinor,
    isOpeningKnown,
    openingDate,
    isOnBudget,
    isZakatCounted,
    institutionName,
    ownerName,
    dayMostMinor,
    closedWeekdays,
    holidaysOf,
    beyond,
    restAccountId,
    onlyAt,
    openingExpiresOn,
    expiryUnit,
    expiryCount,
    expiryOn,
    captureSenderKey,
    icon,
    colour,
    sortOrder,
    lastReconciledOn,
    lastReconciledBalanceMinor,
    archivedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'account';
  @override
  VerificationContext validateIntegrity(
    Insertable<AccountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('jurisdiction')) {
      context.handle(
        _jurisdictionMeta,
        jurisdiction.isAcceptableOrUnknown(
          data['jurisdiction']!,
          _jurisdictionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_jurisdictionMeta);
    }
    if (data.containsKey('opening_balance_minor')) {
      context.handle(
        _openingBalanceMinorMeta,
        openingBalanceMinor.isAcceptableOrUnknown(
          data['opening_balance_minor']!,
          _openingBalanceMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_openingBalanceMinorMeta);
    }
    if (data.containsKey('is_opening_known')) {
      context.handle(
        _isOpeningKnownMeta,
        isOpeningKnown.isAcceptableOrUnknown(
          data['is_opening_known']!,
          _isOpeningKnownMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isOpeningKnownMeta);
    }
    if (data.containsKey('is_on_budget')) {
      context.handle(
        _isOnBudgetMeta,
        isOnBudget.isAcceptableOrUnknown(
          data['is_on_budget']!,
          _isOnBudgetMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isOnBudgetMeta);
    }
    if (data.containsKey('is_zakat_counted')) {
      context.handle(
        _isZakatCountedMeta,
        isZakatCounted.isAcceptableOrUnknown(
          data['is_zakat_counted']!,
          _isZakatCountedMeta,
        ),
      );
    }
    if (data.containsKey('institution_name')) {
      context.handle(
        _institutionNameMeta,
        institutionName.isAcceptableOrUnknown(
          data['institution_name']!,
          _institutionNameMeta,
        ),
      );
    }
    if (data.containsKey('owner_name')) {
      context.handle(
        _ownerNameMeta,
        ownerName.isAcceptableOrUnknown(data['owner_name']!, _ownerNameMeta),
      );
    }
    if (data.containsKey('day_most_minor')) {
      context.handle(
        _dayMostMinorMeta,
        dayMostMinor.isAcceptableOrUnknown(
          data['day_most_minor']!,
          _dayMostMinorMeta,
        ),
      );
    }
    if (data.containsKey('closed_weekdays')) {
      context.handle(
        _closedWeekdaysMeta,
        closedWeekdays.isAcceptableOrUnknown(
          data['closed_weekdays']!,
          _closedWeekdaysMeta,
        ),
      );
    }
    if (data.containsKey('holidays_of')) {
      context.handle(
        _holidaysOfMeta,
        holidaysOf.isAcceptableOrUnknown(data['holidays_of']!, _holidaysOfMeta),
      );
    }
    if (data.containsKey('rest_account_id')) {
      context.handle(
        _restAccountIdMeta,
        restAccountId.isAcceptableOrUnknown(
          data['rest_account_id']!,
          _restAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('only_at')) {
      context.handle(
        _onlyAtMeta,
        onlyAt.isAcceptableOrUnknown(data['only_at']!, _onlyAtMeta),
      );
    }
    if (data.containsKey('expiry_unit')) {
      context.handle(
        _expiryUnitMeta,
        expiryUnit.isAcceptableOrUnknown(data['expiry_unit']!, _expiryUnitMeta),
      );
    }
    if (data.containsKey('expiry_count')) {
      context.handle(
        _expiryCountMeta,
        expiryCount.isAcceptableOrUnknown(
          data['expiry_count']!,
          _expiryCountMeta,
        ),
      );
    }
    if (data.containsKey('expiry_on')) {
      context.handle(
        _expiryOnMeta,
        expiryOn.isAcceptableOrUnknown(data['expiry_on']!, _expiryOnMeta),
      );
    }
    if (data.containsKey('capture_sender_key')) {
      context.handle(
        _captureSenderKeyMeta,
        captureSenderKey.isAcceptableOrUnknown(
          data['capture_sender_key']!,
          _captureSenderKeyMeta,
        ),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('colour')) {
      context.handle(
        _colourMeta,
        colour.isAcceptableOrUnknown(data['colour']!, _colourMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('last_reconciled_balance_minor')) {
      context.handle(
        _lastReconciledBalanceMinorMeta,
        lastReconciledBalanceMinor.isAcceptableOrUnknown(
          data['last_reconciled_balance_minor']!,
          _lastReconciledBalanceMinorMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AccountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AccountRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $AccountTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $AccountTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $AccountTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: $AccountTableTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}type'],
        )!,
      ),
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      jurisdiction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jurisdiction'],
      )!,
      convertibility: $AccountTableTable.$converterconvertibility.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}convertibility'],
        )!,
      ),
      openingBalanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opening_balance_minor'],
      )!,
      isOpeningKnown: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_opening_known'],
      )!,
      openingDate: $AccountTableTable.$converteropeningDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}opening_date'],
        )!,
      ),
      isOnBudget: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_on_budget'],
      )!,
      isZakatCounted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_zakat_counted'],
      )!,
      institutionName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}institution_name'],
      ),
      ownerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_name'],
      ),
      dayMostMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_most_minor'],
      ),
      closedWeekdays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}closed_weekdays'],
      )!,
      holidaysOf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}holidays_of'],
      ),
      beyond: $AccountTableTable.$converterbeyondn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}beyond'],
        ),
      ),
      restAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rest_account_id'],
      ),
      onlyAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}only_at'],
      ),
      openingExpiresOn: $AccountTableTable.$converteropeningExpiresOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}opening_expires_on'],
        ),
      ),
      expiryUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_unit'],
      ),
      expiryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expiry_count'],
      ),
      expiryOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_on'],
      ),
      captureSenderKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}capture_sender_key'],
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      colour: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}colour'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      lastReconciledOn: $AccountTableTable.$converterlastReconciledOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}last_reconciled_on'],
        ),
      ),
      lastReconciledBalanceMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_reconciled_balance_minor'],
      ),
      archivedAt: $AccountTableTable.$converterarchivedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}archived_at'],
        ),
      ),
    );
  }

  @override
  $AccountTableTable createAlias(String alias) {
    return $AccountTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<AccountType, String> $convertertype =
      const EnumConverter(AccountType.values);
  static TypeConverter<Convertibility, String> $converterconvertibility =
      const EnumConverter(Convertibility.values);
  static TypeConverter<Day, String> $converteropeningDate =
      const DayConverter();
  static TypeConverter<BeyondLimit, String> $converterbeyond =
      const EnumConverter(BeyondLimit.values);
  static TypeConverter<BeyondLimit?, String?> $converterbeyondn =
      NullAwareTypeConverter.wrap($converterbeyond);
  static TypeConverter<Day, String> $converteropeningExpiresOn =
      const DayConverter();
  static TypeConverter<Day?, String?> $converteropeningExpiresOnn =
      NullAwareTypeConverter.wrap($converteropeningExpiresOn);
  static TypeConverter<Day, String> $converterlastReconciledOn =
      const DayConverter();
  static TypeConverter<Day?, String?> $converterlastReconciledOnn =
      NullAwareTypeConverter.wrap($converterlastReconciledOn);
  static TypeConverter<DateTime, int> $converterarchivedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterarchivedAtn =
      NullAwareTypeConverter.wrap($converterarchivedAt);
  @override
  bool get isStrict => true;
}

class AccountRow extends DataClass implements Insertable<AccountRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String name;
  final AccountType type;
  final String currency;
  final String jurisdiction;
  final Convertibility convertibility;
  final int openingBalanceMinor;
  final bool isOpeningKnown;
  final Day openingDate;
  final bool isOnBudget;

  /// The user counts it for zakat (`ENG-032`).
  final bool isZakatCounted;
  final String? institutionName;

  /// Whom it belongs to, as the user names them. Null for their own.
  final String? ownerName;

  /// The limits of the account (`LED-014`): the most its purchases take in one
  /// day, a bit for each weekday it pays nothing, Monday first, and the country
  /// whose public holidays it does not work on.
  final int? dayMostMinor;
  final int closedWeekdays;
  final String? holidaysOf;

  /// What happens beyond them. Null exactly when it has none.
  final BeyondLimit? beyond;
  final String? restAccountId;

  /// The only places where its money works, a limit too, and the last day of
  /// use of what it started with (`LED-015`).
  final String? onlyAt;
  final Day? openingExpiresOn;

  /// The rule for the last day of what arrives (`ENG-034` rule 7): `date` is a
  /// day of the year, [expiryOn], so many years after that of the arrival.
  final String? expiryUnit;
  final int? expiryCount;
  final String? expiryOn;
  final String? captureSenderKey;
  final String? icon;
  final String? colour;
  final int sortOrder;
  final Day? lastReconciledOn;
  final int? lastReconciledBalanceMinor;
  final DateTime? archivedAt;
  const AccountRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.name,
    required this.type,
    required this.currency,
    required this.jurisdiction,
    required this.convertibility,
    required this.openingBalanceMinor,
    required this.isOpeningKnown,
    required this.openingDate,
    required this.isOnBudget,
    required this.isZakatCounted,
    this.institutionName,
    this.ownerName,
    this.dayMostMinor,
    required this.closedWeekdays,
    this.holidaysOf,
    this.beyond,
    this.restAccountId,
    this.onlyAt,
    this.openingExpiresOn,
    this.expiryUnit,
    this.expiryCount,
    this.expiryOn,
    this.captureSenderKey,
    this.icon,
    this.colour,
    required this.sortOrder,
    this.lastReconciledOn,
    this.lastReconciledBalanceMinor,
    this.archivedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $AccountTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $AccountTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $AccountTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['name'] = Variable<String>(name);
    {
      map['type'] = Variable<String>(
        $AccountTableTable.$convertertype.toSql(type),
      );
    }
    map['currency'] = Variable<String>(currency);
    map['jurisdiction'] = Variable<String>(jurisdiction);
    {
      map['convertibility'] = Variable<String>(
        $AccountTableTable.$converterconvertibility.toSql(convertibility),
      );
    }
    map['opening_balance_minor'] = Variable<int>(openingBalanceMinor);
    map['is_opening_known'] = Variable<bool>(isOpeningKnown);
    {
      map['opening_date'] = Variable<String>(
        $AccountTableTable.$converteropeningDate.toSql(openingDate),
      );
    }
    map['is_on_budget'] = Variable<bool>(isOnBudget);
    map['is_zakat_counted'] = Variable<bool>(isZakatCounted);
    if (!nullToAbsent || institutionName != null) {
      map['institution_name'] = Variable<String>(institutionName);
    }
    if (!nullToAbsent || ownerName != null) {
      map['owner_name'] = Variable<String>(ownerName);
    }
    if (!nullToAbsent || dayMostMinor != null) {
      map['day_most_minor'] = Variable<int>(dayMostMinor);
    }
    map['closed_weekdays'] = Variable<int>(closedWeekdays);
    if (!nullToAbsent || holidaysOf != null) {
      map['holidays_of'] = Variable<String>(holidaysOf);
    }
    if (!nullToAbsent || beyond != null) {
      map['beyond'] = Variable<String>(
        $AccountTableTable.$converterbeyondn.toSql(beyond),
      );
    }
    if (!nullToAbsent || restAccountId != null) {
      map['rest_account_id'] = Variable<String>(restAccountId);
    }
    if (!nullToAbsent || onlyAt != null) {
      map['only_at'] = Variable<String>(onlyAt);
    }
    if (!nullToAbsent || openingExpiresOn != null) {
      map['opening_expires_on'] = Variable<String>(
        $AccountTableTable.$converteropeningExpiresOnn.toSql(openingExpiresOn),
      );
    }
    if (!nullToAbsent || expiryUnit != null) {
      map['expiry_unit'] = Variable<String>(expiryUnit);
    }
    if (!nullToAbsent || expiryCount != null) {
      map['expiry_count'] = Variable<int>(expiryCount);
    }
    if (!nullToAbsent || expiryOn != null) {
      map['expiry_on'] = Variable<String>(expiryOn);
    }
    if (!nullToAbsent || captureSenderKey != null) {
      map['capture_sender_key'] = Variable<String>(captureSenderKey);
    }
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    if (!nullToAbsent || colour != null) {
      map['colour'] = Variable<String>(colour);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || lastReconciledOn != null) {
      map['last_reconciled_on'] = Variable<String>(
        $AccountTableTable.$converterlastReconciledOnn.toSql(lastReconciledOn),
      );
    }
    if (!nullToAbsent || lastReconciledBalanceMinor != null) {
      map['last_reconciled_balance_minor'] = Variable<int>(
        lastReconciledBalanceMinor,
      );
    }
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(
        $AccountTableTable.$converterarchivedAtn.toSql(archivedAt),
      );
    }
    return map;
  }

  AccountTableCompanion toCompanion(bool nullToAbsent) {
    return AccountTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      type: Value(type),
      currency: Value(currency),
      jurisdiction: Value(jurisdiction),
      convertibility: Value(convertibility),
      openingBalanceMinor: Value(openingBalanceMinor),
      isOpeningKnown: Value(isOpeningKnown),
      openingDate: Value(openingDate),
      isOnBudget: Value(isOnBudget),
      isZakatCounted: Value(isZakatCounted),
      institutionName: institutionName == null && nullToAbsent
          ? const Value.absent()
          : Value(institutionName),
      ownerName: ownerName == null && nullToAbsent
          ? const Value.absent()
          : Value(ownerName),
      dayMostMinor: dayMostMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(dayMostMinor),
      closedWeekdays: Value(closedWeekdays),
      holidaysOf: holidaysOf == null && nullToAbsent
          ? const Value.absent()
          : Value(holidaysOf),
      beyond: beyond == null && nullToAbsent
          ? const Value.absent()
          : Value(beyond),
      restAccountId: restAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(restAccountId),
      onlyAt: onlyAt == null && nullToAbsent
          ? const Value.absent()
          : Value(onlyAt),
      openingExpiresOn: openingExpiresOn == null && nullToAbsent
          ? const Value.absent()
          : Value(openingExpiresOn),
      expiryUnit: expiryUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryUnit),
      expiryCount: expiryCount == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryCount),
      expiryOn: expiryOn == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryOn),
      captureSenderKey: captureSenderKey == null && nullToAbsent
          ? const Value.absent()
          : Value(captureSenderKey),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      colour: colour == null && nullToAbsent
          ? const Value.absent()
          : Value(colour),
      sortOrder: Value(sortOrder),
      lastReconciledOn: lastReconciledOn == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReconciledOn),
      lastReconciledBalanceMinor:
          lastReconciledBalanceMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReconciledBalanceMinor),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
    );
  }

  factory AccountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AccountRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<AccountType>(json['type']),
      currency: serializer.fromJson<String>(json['currency']),
      jurisdiction: serializer.fromJson<String>(json['jurisdiction']),
      convertibility: serializer.fromJson<Convertibility>(
        json['convertibility'],
      ),
      openingBalanceMinor: serializer.fromJson<int>(
        json['openingBalanceMinor'],
      ),
      isOpeningKnown: serializer.fromJson<bool>(json['isOpeningKnown']),
      openingDate: serializer.fromJson<Day>(json['openingDate']),
      isOnBudget: serializer.fromJson<bool>(json['isOnBudget']),
      isZakatCounted: serializer.fromJson<bool>(json['isZakatCounted']),
      institutionName: serializer.fromJson<String?>(json['institutionName']),
      ownerName: serializer.fromJson<String?>(json['ownerName']),
      dayMostMinor: serializer.fromJson<int?>(json['dayMostMinor']),
      closedWeekdays: serializer.fromJson<int>(json['closedWeekdays']),
      holidaysOf: serializer.fromJson<String?>(json['holidaysOf']),
      beyond: serializer.fromJson<BeyondLimit?>(json['beyond']),
      restAccountId: serializer.fromJson<String?>(json['restAccountId']),
      onlyAt: serializer.fromJson<String?>(json['onlyAt']),
      openingExpiresOn: serializer.fromJson<Day?>(json['openingExpiresOn']),
      expiryUnit: serializer.fromJson<String?>(json['expiryUnit']),
      expiryCount: serializer.fromJson<int?>(json['expiryCount']),
      expiryOn: serializer.fromJson<String?>(json['expiryOn']),
      captureSenderKey: serializer.fromJson<String?>(json['captureSenderKey']),
      icon: serializer.fromJson<String?>(json['icon']),
      colour: serializer.fromJson<String?>(json['colour']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      lastReconciledOn: serializer.fromJson<Day?>(json['lastReconciledOn']),
      lastReconciledBalanceMinor: serializer.fromJson<int?>(
        json['lastReconciledBalanceMinor'],
      ),
      archivedAt: serializer.fromJson<DateTime?>(json['archivedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<AccountType>(type),
      'currency': serializer.toJson<String>(currency),
      'jurisdiction': serializer.toJson<String>(jurisdiction),
      'convertibility': serializer.toJson<Convertibility>(convertibility),
      'openingBalanceMinor': serializer.toJson<int>(openingBalanceMinor),
      'isOpeningKnown': serializer.toJson<bool>(isOpeningKnown),
      'openingDate': serializer.toJson<Day>(openingDate),
      'isOnBudget': serializer.toJson<bool>(isOnBudget),
      'isZakatCounted': serializer.toJson<bool>(isZakatCounted),
      'institutionName': serializer.toJson<String?>(institutionName),
      'ownerName': serializer.toJson<String?>(ownerName),
      'dayMostMinor': serializer.toJson<int?>(dayMostMinor),
      'closedWeekdays': serializer.toJson<int>(closedWeekdays),
      'holidaysOf': serializer.toJson<String?>(holidaysOf),
      'beyond': serializer.toJson<BeyondLimit?>(beyond),
      'restAccountId': serializer.toJson<String?>(restAccountId),
      'onlyAt': serializer.toJson<String?>(onlyAt),
      'openingExpiresOn': serializer.toJson<Day?>(openingExpiresOn),
      'expiryUnit': serializer.toJson<String?>(expiryUnit),
      'expiryCount': serializer.toJson<int?>(expiryCount),
      'expiryOn': serializer.toJson<String?>(expiryOn),
      'captureSenderKey': serializer.toJson<String?>(captureSenderKey),
      'icon': serializer.toJson<String?>(icon),
      'colour': serializer.toJson<String?>(colour),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'lastReconciledOn': serializer.toJson<Day?>(lastReconciledOn),
      'lastReconciledBalanceMinor': serializer.toJson<int?>(
        lastReconciledBalanceMinor,
      ),
      'archivedAt': serializer.toJson<DateTime?>(archivedAt),
    };
  }

  AccountRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? name,
    AccountType? type,
    String? currency,
    String? jurisdiction,
    Convertibility? convertibility,
    int? openingBalanceMinor,
    bool? isOpeningKnown,
    Day? openingDate,
    bool? isOnBudget,
    bool? isZakatCounted,
    Value<String?> institutionName = const Value.absent(),
    Value<String?> ownerName = const Value.absent(),
    Value<int?> dayMostMinor = const Value.absent(),
    int? closedWeekdays,
    Value<String?> holidaysOf = const Value.absent(),
    Value<BeyondLimit?> beyond = const Value.absent(),
    Value<String?> restAccountId = const Value.absent(),
    Value<String?> onlyAt = const Value.absent(),
    Value<Day?> openingExpiresOn = const Value.absent(),
    Value<String?> expiryUnit = const Value.absent(),
    Value<int?> expiryCount = const Value.absent(),
    Value<String?> expiryOn = const Value.absent(),
    Value<String?> captureSenderKey = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    int? sortOrder,
    Value<Day?> lastReconciledOn = const Value.absent(),
    Value<int?> lastReconciledBalanceMinor = const Value.absent(),
    Value<DateTime?> archivedAt = const Value.absent(),
  }) => AccountRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
    type: type ?? this.type,
    currency: currency ?? this.currency,
    jurisdiction: jurisdiction ?? this.jurisdiction,
    convertibility: convertibility ?? this.convertibility,
    openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
    isOpeningKnown: isOpeningKnown ?? this.isOpeningKnown,
    openingDate: openingDate ?? this.openingDate,
    isOnBudget: isOnBudget ?? this.isOnBudget,
    isZakatCounted: isZakatCounted ?? this.isZakatCounted,
    institutionName: institutionName.present
        ? institutionName.value
        : this.institutionName,
    ownerName: ownerName.present ? ownerName.value : this.ownerName,
    dayMostMinor: dayMostMinor.present ? dayMostMinor.value : this.dayMostMinor,
    closedWeekdays: closedWeekdays ?? this.closedWeekdays,
    holidaysOf: holidaysOf.present ? holidaysOf.value : this.holidaysOf,
    beyond: beyond.present ? beyond.value : this.beyond,
    restAccountId: restAccountId.present
        ? restAccountId.value
        : this.restAccountId,
    onlyAt: onlyAt.present ? onlyAt.value : this.onlyAt,
    openingExpiresOn: openingExpiresOn.present
        ? openingExpiresOn.value
        : this.openingExpiresOn,
    expiryUnit: expiryUnit.present ? expiryUnit.value : this.expiryUnit,
    expiryCount: expiryCount.present ? expiryCount.value : this.expiryCount,
    expiryOn: expiryOn.present ? expiryOn.value : this.expiryOn,
    captureSenderKey: captureSenderKey.present
        ? captureSenderKey.value
        : this.captureSenderKey,
    icon: icon.present ? icon.value : this.icon,
    colour: colour.present ? colour.value : this.colour,
    sortOrder: sortOrder ?? this.sortOrder,
    lastReconciledOn: lastReconciledOn.present
        ? lastReconciledOn.value
        : this.lastReconciledOn,
    lastReconciledBalanceMinor: lastReconciledBalanceMinor.present
        ? lastReconciledBalanceMinor.value
        : this.lastReconciledBalanceMinor,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
  );
  AccountRow copyWithCompanion(AccountTableCompanion data) {
    return AccountRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      currency: data.currency.present ? data.currency.value : this.currency,
      jurisdiction: data.jurisdiction.present
          ? data.jurisdiction.value
          : this.jurisdiction,
      convertibility: data.convertibility.present
          ? data.convertibility.value
          : this.convertibility,
      openingBalanceMinor: data.openingBalanceMinor.present
          ? data.openingBalanceMinor.value
          : this.openingBalanceMinor,
      isOpeningKnown: data.isOpeningKnown.present
          ? data.isOpeningKnown.value
          : this.isOpeningKnown,
      openingDate: data.openingDate.present
          ? data.openingDate.value
          : this.openingDate,
      isOnBudget: data.isOnBudget.present
          ? data.isOnBudget.value
          : this.isOnBudget,
      isZakatCounted: data.isZakatCounted.present
          ? data.isZakatCounted.value
          : this.isZakatCounted,
      institutionName: data.institutionName.present
          ? data.institutionName.value
          : this.institutionName,
      ownerName: data.ownerName.present ? data.ownerName.value : this.ownerName,
      dayMostMinor: data.dayMostMinor.present
          ? data.dayMostMinor.value
          : this.dayMostMinor,
      closedWeekdays: data.closedWeekdays.present
          ? data.closedWeekdays.value
          : this.closedWeekdays,
      holidaysOf: data.holidaysOf.present
          ? data.holidaysOf.value
          : this.holidaysOf,
      beyond: data.beyond.present ? data.beyond.value : this.beyond,
      restAccountId: data.restAccountId.present
          ? data.restAccountId.value
          : this.restAccountId,
      onlyAt: data.onlyAt.present ? data.onlyAt.value : this.onlyAt,
      openingExpiresOn: data.openingExpiresOn.present
          ? data.openingExpiresOn.value
          : this.openingExpiresOn,
      expiryUnit: data.expiryUnit.present
          ? data.expiryUnit.value
          : this.expiryUnit,
      expiryCount: data.expiryCount.present
          ? data.expiryCount.value
          : this.expiryCount,
      expiryOn: data.expiryOn.present ? data.expiryOn.value : this.expiryOn,
      captureSenderKey: data.captureSenderKey.present
          ? data.captureSenderKey.value
          : this.captureSenderKey,
      icon: data.icon.present ? data.icon.value : this.icon,
      colour: data.colour.present ? data.colour.value : this.colour,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      lastReconciledOn: data.lastReconciledOn.present
          ? data.lastReconciledOn.value
          : this.lastReconciledOn,
      lastReconciledBalanceMinor: data.lastReconciledBalanceMinor.present
          ? data.lastReconciledBalanceMinor.value
          : this.lastReconciledBalanceMinor,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AccountRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('jurisdiction: $jurisdiction, ')
          ..write('convertibility: $convertibility, ')
          ..write('openingBalanceMinor: $openingBalanceMinor, ')
          ..write('isOpeningKnown: $isOpeningKnown, ')
          ..write('openingDate: $openingDate, ')
          ..write('isOnBudget: $isOnBudget, ')
          ..write('isZakatCounted: $isZakatCounted, ')
          ..write('institutionName: $institutionName, ')
          ..write('ownerName: $ownerName, ')
          ..write('dayMostMinor: $dayMostMinor, ')
          ..write('closedWeekdays: $closedWeekdays, ')
          ..write('holidaysOf: $holidaysOf, ')
          ..write('beyond: $beyond, ')
          ..write('restAccountId: $restAccountId, ')
          ..write('onlyAt: $onlyAt, ')
          ..write('openingExpiresOn: $openingExpiresOn, ')
          ..write('expiryUnit: $expiryUnit, ')
          ..write('expiryCount: $expiryCount, ')
          ..write('expiryOn: $expiryOn, ')
          ..write('captureSenderKey: $captureSenderKey, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('lastReconciledOn: $lastReconciledOn, ')
          ..write('lastReconciledBalanceMinor: $lastReconciledBalanceMinor, ')
          ..write('archivedAt: $archivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
    type,
    currency,
    jurisdiction,
    convertibility,
    openingBalanceMinor,
    isOpeningKnown,
    openingDate,
    isOnBudget,
    isZakatCounted,
    institutionName,
    ownerName,
    dayMostMinor,
    closedWeekdays,
    holidaysOf,
    beyond,
    restAccountId,
    onlyAt,
    openingExpiresOn,
    expiryUnit,
    expiryCount,
    expiryOn,
    captureSenderKey,
    icon,
    colour,
    sortOrder,
    lastReconciledOn,
    lastReconciledBalanceMinor,
    archivedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AccountRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.type == this.type &&
          other.currency == this.currency &&
          other.jurisdiction == this.jurisdiction &&
          other.convertibility == this.convertibility &&
          other.openingBalanceMinor == this.openingBalanceMinor &&
          other.isOpeningKnown == this.isOpeningKnown &&
          other.openingDate == this.openingDate &&
          other.isOnBudget == this.isOnBudget &&
          other.isZakatCounted == this.isZakatCounted &&
          other.institutionName == this.institutionName &&
          other.ownerName == this.ownerName &&
          other.dayMostMinor == this.dayMostMinor &&
          other.closedWeekdays == this.closedWeekdays &&
          other.holidaysOf == this.holidaysOf &&
          other.beyond == this.beyond &&
          other.restAccountId == this.restAccountId &&
          other.onlyAt == this.onlyAt &&
          other.openingExpiresOn == this.openingExpiresOn &&
          other.expiryUnit == this.expiryUnit &&
          other.expiryCount == this.expiryCount &&
          other.expiryOn == this.expiryOn &&
          other.captureSenderKey == this.captureSenderKey &&
          other.icon == this.icon &&
          other.colour == this.colour &&
          other.sortOrder == this.sortOrder &&
          other.lastReconciledOn == this.lastReconciledOn &&
          other.lastReconciledBalanceMinor == this.lastReconciledBalanceMinor &&
          other.archivedAt == this.archivedAt);
}

class AccountTableCompanion extends UpdateCompanion<AccountRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> name;
  final Value<AccountType> type;
  final Value<String> currency;
  final Value<String> jurisdiction;
  final Value<Convertibility> convertibility;
  final Value<int> openingBalanceMinor;
  final Value<bool> isOpeningKnown;
  final Value<Day> openingDate;
  final Value<bool> isOnBudget;
  final Value<bool> isZakatCounted;
  final Value<String?> institutionName;
  final Value<String?> ownerName;
  final Value<int?> dayMostMinor;
  final Value<int> closedWeekdays;
  final Value<String?> holidaysOf;
  final Value<BeyondLimit?> beyond;
  final Value<String?> restAccountId;
  final Value<String?> onlyAt;
  final Value<Day?> openingExpiresOn;
  final Value<String?> expiryUnit;
  final Value<int?> expiryCount;
  final Value<String?> expiryOn;
  final Value<String?> captureSenderKey;
  final Value<String?> icon;
  final Value<String?> colour;
  final Value<int> sortOrder;
  final Value<Day?> lastReconciledOn;
  final Value<int?> lastReconciledBalanceMinor;
  final Value<DateTime?> archivedAt;
  final Value<int> rowid;
  const AccountTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.currency = const Value.absent(),
    this.jurisdiction = const Value.absent(),
    this.convertibility = const Value.absent(),
    this.openingBalanceMinor = const Value.absent(),
    this.isOpeningKnown = const Value.absent(),
    this.openingDate = const Value.absent(),
    this.isOnBudget = const Value.absent(),
    this.isZakatCounted = const Value.absent(),
    this.institutionName = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.dayMostMinor = const Value.absent(),
    this.closedWeekdays = const Value.absent(),
    this.holidaysOf = const Value.absent(),
    this.beyond = const Value.absent(),
    this.restAccountId = const Value.absent(),
    this.onlyAt = const Value.absent(),
    this.openingExpiresOn = const Value.absent(),
    this.expiryUnit = const Value.absent(),
    this.expiryCount = const Value.absent(),
    this.expiryOn = const Value.absent(),
    this.captureSenderKey = const Value.absent(),
    this.icon = const Value.absent(),
    this.colour = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.lastReconciledOn = const Value.absent(),
    this.lastReconciledBalanceMinor = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AccountTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String name,
    required AccountType type,
    required String currency,
    required String jurisdiction,
    required Convertibility convertibility,
    required int openingBalanceMinor,
    required bool isOpeningKnown,
    required Day openingDate,
    required bool isOnBudget,
    this.isZakatCounted = const Value.absent(),
    this.institutionName = const Value.absent(),
    this.ownerName = const Value.absent(),
    this.dayMostMinor = const Value.absent(),
    this.closedWeekdays = const Value.absent(),
    this.holidaysOf = const Value.absent(),
    this.beyond = const Value.absent(),
    this.restAccountId = const Value.absent(),
    this.onlyAt = const Value.absent(),
    this.openingExpiresOn = const Value.absent(),
    this.expiryUnit = const Value.absent(),
    this.expiryCount = const Value.absent(),
    this.expiryOn = const Value.absent(),
    this.captureSenderKey = const Value.absent(),
    this.icon = const Value.absent(),
    this.colour = const Value.absent(),
    required int sortOrder,
    this.lastReconciledOn = const Value.absent(),
    this.lastReconciledBalanceMinor = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       name = Value(name),
       type = Value(type),
       currency = Value(currency),
       jurisdiction = Value(jurisdiction),
       convertibility = Value(convertibility),
       openingBalanceMinor = Value(openingBalanceMinor),
       isOpeningKnown = Value(isOpeningKnown),
       openingDate = Value(openingDate),
       isOnBudget = Value(isOnBudget),
       sortOrder = Value(sortOrder);
  static Insertable<AccountRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? currency,
    Expression<String>? jurisdiction,
    Expression<String>? convertibility,
    Expression<int>? openingBalanceMinor,
    Expression<bool>? isOpeningKnown,
    Expression<String>? openingDate,
    Expression<bool>? isOnBudget,
    Expression<bool>? isZakatCounted,
    Expression<String>? institutionName,
    Expression<String>? ownerName,
    Expression<int>? dayMostMinor,
    Expression<int>? closedWeekdays,
    Expression<String>? holidaysOf,
    Expression<String>? beyond,
    Expression<String>? restAccountId,
    Expression<String>? onlyAt,
    Expression<String>? openingExpiresOn,
    Expression<String>? expiryUnit,
    Expression<int>? expiryCount,
    Expression<String>? expiryOn,
    Expression<String>? captureSenderKey,
    Expression<String>? icon,
    Expression<String>? colour,
    Expression<int>? sortOrder,
    Expression<String>? lastReconciledOn,
    Expression<int>? lastReconciledBalanceMinor,
    Expression<int>? archivedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (currency != null) 'currency': currency,
      if (jurisdiction != null) 'jurisdiction': jurisdiction,
      if (convertibility != null) 'convertibility': convertibility,
      if (openingBalanceMinor != null)
        'opening_balance_minor': openingBalanceMinor,
      if (isOpeningKnown != null) 'is_opening_known': isOpeningKnown,
      if (openingDate != null) 'opening_date': openingDate,
      if (isOnBudget != null) 'is_on_budget': isOnBudget,
      if (isZakatCounted != null) 'is_zakat_counted': isZakatCounted,
      if (institutionName != null) 'institution_name': institutionName,
      if (ownerName != null) 'owner_name': ownerName,
      if (dayMostMinor != null) 'day_most_minor': dayMostMinor,
      if (closedWeekdays != null) 'closed_weekdays': closedWeekdays,
      if (holidaysOf != null) 'holidays_of': holidaysOf,
      if (beyond != null) 'beyond': beyond,
      if (restAccountId != null) 'rest_account_id': restAccountId,
      if (onlyAt != null) 'only_at': onlyAt,
      if (openingExpiresOn != null) 'opening_expires_on': openingExpiresOn,
      if (expiryUnit != null) 'expiry_unit': expiryUnit,
      if (expiryCount != null) 'expiry_count': expiryCount,
      if (expiryOn != null) 'expiry_on': expiryOn,
      if (captureSenderKey != null) 'capture_sender_key': captureSenderKey,
      if (icon != null) 'icon': icon,
      if (colour != null) 'colour': colour,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (lastReconciledOn != null) 'last_reconciled_on': lastReconciledOn,
      if (lastReconciledBalanceMinor != null)
        'last_reconciled_balance_minor': lastReconciledBalanceMinor,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AccountTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? name,
    Value<AccountType>? type,
    Value<String>? currency,
    Value<String>? jurisdiction,
    Value<Convertibility>? convertibility,
    Value<int>? openingBalanceMinor,
    Value<bool>? isOpeningKnown,
    Value<Day>? openingDate,
    Value<bool>? isOnBudget,
    Value<bool>? isZakatCounted,
    Value<String?>? institutionName,
    Value<String?>? ownerName,
    Value<int?>? dayMostMinor,
    Value<int>? closedWeekdays,
    Value<String?>? holidaysOf,
    Value<BeyondLimit?>? beyond,
    Value<String?>? restAccountId,
    Value<String?>? onlyAt,
    Value<Day?>? openingExpiresOn,
    Value<String?>? expiryUnit,
    Value<int?>? expiryCount,
    Value<String?>? expiryOn,
    Value<String?>? captureSenderKey,
    Value<String?>? icon,
    Value<String?>? colour,
    Value<int>? sortOrder,
    Value<Day?>? lastReconciledOn,
    Value<int?>? lastReconciledBalanceMinor,
    Value<DateTime?>? archivedAt,
    Value<int>? rowid,
  }) {
    return AccountTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      type: type ?? this.type,
      currency: currency ?? this.currency,
      jurisdiction: jurisdiction ?? this.jurisdiction,
      convertibility: convertibility ?? this.convertibility,
      openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
      isOpeningKnown: isOpeningKnown ?? this.isOpeningKnown,
      openingDate: openingDate ?? this.openingDate,
      isOnBudget: isOnBudget ?? this.isOnBudget,
      isZakatCounted: isZakatCounted ?? this.isZakatCounted,
      institutionName: institutionName ?? this.institutionName,
      ownerName: ownerName ?? this.ownerName,
      dayMostMinor: dayMostMinor ?? this.dayMostMinor,
      closedWeekdays: closedWeekdays ?? this.closedWeekdays,
      holidaysOf: holidaysOf ?? this.holidaysOf,
      beyond: beyond ?? this.beyond,
      restAccountId: restAccountId ?? this.restAccountId,
      onlyAt: onlyAt ?? this.onlyAt,
      openingExpiresOn: openingExpiresOn ?? this.openingExpiresOn,
      expiryUnit: expiryUnit ?? this.expiryUnit,
      expiryCount: expiryCount ?? this.expiryCount,
      expiryOn: expiryOn ?? this.expiryOn,
      captureSenderKey: captureSenderKey ?? this.captureSenderKey,
      icon: icon ?? this.icon,
      colour: colour ?? this.colour,
      sortOrder: sortOrder ?? this.sortOrder,
      lastReconciledOn: lastReconciledOn ?? this.lastReconciledOn,
      lastReconciledBalanceMinor:
          lastReconciledBalanceMinor ?? this.lastReconciledBalanceMinor,
      archivedAt: archivedAt ?? this.archivedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $AccountTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $AccountTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $AccountTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(
        $AccountTableTable.$convertertype.toSql(type.value),
      );
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (jurisdiction.present) {
      map['jurisdiction'] = Variable<String>(jurisdiction.value);
    }
    if (convertibility.present) {
      map['convertibility'] = Variable<String>(
        $AccountTableTable.$converterconvertibility.toSql(convertibility.value),
      );
    }
    if (openingBalanceMinor.present) {
      map['opening_balance_minor'] = Variable<int>(openingBalanceMinor.value);
    }
    if (isOpeningKnown.present) {
      map['is_opening_known'] = Variable<bool>(isOpeningKnown.value);
    }
    if (openingDate.present) {
      map['opening_date'] = Variable<String>(
        $AccountTableTable.$converteropeningDate.toSql(openingDate.value),
      );
    }
    if (isOnBudget.present) {
      map['is_on_budget'] = Variable<bool>(isOnBudget.value);
    }
    if (isZakatCounted.present) {
      map['is_zakat_counted'] = Variable<bool>(isZakatCounted.value);
    }
    if (institutionName.present) {
      map['institution_name'] = Variable<String>(institutionName.value);
    }
    if (ownerName.present) {
      map['owner_name'] = Variable<String>(ownerName.value);
    }
    if (dayMostMinor.present) {
      map['day_most_minor'] = Variable<int>(dayMostMinor.value);
    }
    if (closedWeekdays.present) {
      map['closed_weekdays'] = Variable<int>(closedWeekdays.value);
    }
    if (holidaysOf.present) {
      map['holidays_of'] = Variable<String>(holidaysOf.value);
    }
    if (beyond.present) {
      map['beyond'] = Variable<String>(
        $AccountTableTable.$converterbeyondn.toSql(beyond.value),
      );
    }
    if (restAccountId.present) {
      map['rest_account_id'] = Variable<String>(restAccountId.value);
    }
    if (onlyAt.present) {
      map['only_at'] = Variable<String>(onlyAt.value);
    }
    if (openingExpiresOn.present) {
      map['opening_expires_on'] = Variable<String>(
        $AccountTableTable.$converteropeningExpiresOnn.toSql(
          openingExpiresOn.value,
        ),
      );
    }
    if (expiryUnit.present) {
      map['expiry_unit'] = Variable<String>(expiryUnit.value);
    }
    if (expiryCount.present) {
      map['expiry_count'] = Variable<int>(expiryCount.value);
    }
    if (expiryOn.present) {
      map['expiry_on'] = Variable<String>(expiryOn.value);
    }
    if (captureSenderKey.present) {
      map['capture_sender_key'] = Variable<String>(captureSenderKey.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (lastReconciledOn.present) {
      map['last_reconciled_on'] = Variable<String>(
        $AccountTableTable.$converterlastReconciledOnn.toSql(
          lastReconciledOn.value,
        ),
      );
    }
    if (lastReconciledBalanceMinor.present) {
      map['last_reconciled_balance_minor'] = Variable<int>(
        lastReconciledBalanceMinor.value,
      );
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(
        $AccountTableTable.$converterarchivedAtn.toSql(archivedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AccountTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('currency: $currency, ')
          ..write('jurisdiction: $jurisdiction, ')
          ..write('convertibility: $convertibility, ')
          ..write('openingBalanceMinor: $openingBalanceMinor, ')
          ..write('isOpeningKnown: $isOpeningKnown, ')
          ..write('openingDate: $openingDate, ')
          ..write('isOnBudget: $isOnBudget, ')
          ..write('isZakatCounted: $isZakatCounted, ')
          ..write('institutionName: $institutionName, ')
          ..write('ownerName: $ownerName, ')
          ..write('dayMostMinor: $dayMostMinor, ')
          ..write('closedWeekdays: $closedWeekdays, ')
          ..write('holidaysOf: $holidaysOf, ')
          ..write('beyond: $beyond, ')
          ..write('restAccountId: $restAccountId, ')
          ..write('onlyAt: $onlyAt, ')
          ..write('openingExpiresOn: $openingExpiresOn, ')
          ..write('expiryUnit: $expiryUnit, ')
          ..write('expiryCount: $expiryCount, ')
          ..write('expiryOn: $expiryOn, ')
          ..write('captureSenderKey: $captureSenderKey, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('lastReconciledOn: $lastReconciledOn, ')
          ..write('lastReconciledBalanceMinor: $lastReconciledBalanceMinor, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoryTableTable extends CategoryTable
    with TableInfo<$CategoryTableTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoryTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CategoryTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CategoryTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CategoryTableTable.$converterdeletedAtn);
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES category (id)',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameKeyMeta = const VerificationMeta(
    'nameKey',
  );
  @override
  late final GeneratedColumn<String> nameKey = GeneratedColumn<String>(
    'name_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CategoryKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        check: () => kind.isIn(const ['expense', 'income', 'transfer']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CategoryKind>($CategoryTableTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<CategoryNature, String> nature =
      GeneratedColumn<String>(
        'nature',
        aliasedName,
        false,
        check: () => nature.isIn(const ['fixed', 'essential', 'discretionary']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CategoryNature>($CategoryTableTable.$converternature);
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colourMeta = const VerificationMeta('colour');
  @override
  late final GeneratedColumn<String> colour = GeneratedColumn<String>(
    'colour',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SystemCategory?, String>
  systemKey = GeneratedColumn<String>(
    'system_key',
    aliasedName,
    true,
    check: () => systemKey.isIn(const [
      'fx_and_fees',
      'untracked_cash',
      'uncategorised',
      'transfer',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<SystemCategory?>($CategoryTableTable.$convertersystemKeyn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> archivedAt =
      GeneratedColumn<int>(
        'archived_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CategoryTableTable.$converterarchivedAtn);
  static const VerificationMeta _seedKeyMeta = const VerificationMeta(
    'seedKey',
  );
  @override
  late final GeneratedColumn<String> seedKey = GeneratedColumn<String>(
    'seed_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mergedIntoIdMeta = const VerificationMeta(
    'mergedIntoId',
  );
  @override
  late final GeneratedColumn<String> mergedIntoId = GeneratedColumn<String>(
    'merged_into_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES category (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    parentId,
    name,
    nameKey,
    kind,
    nature,
    icon,
    colour,
    sortOrder,
    systemKey,
    archivedAt,
    seedKey,
    mergedIntoId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'category';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('name_key')) {
      context.handle(
        _nameKeyMeta,
        nameKey.isAcceptableOrUnknown(data['name_key']!, _nameKeyMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('colour')) {
      context.handle(
        _colourMeta,
        colour.isAcceptableOrUnknown(data['colour']!, _colourMeta),
      );
    } else if (isInserting) {
      context.missing(_colourMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('seed_key')) {
      context.handle(
        _seedKeyMeta,
        seedKey.isAcceptableOrUnknown(data['seed_key']!, _seedKeyMeta),
      );
    }
    if (data.containsKey('merged_into_id')) {
      context.handle(
        _mergedIntoIdMeta,
        mergedIntoId.isAcceptableOrUnknown(
          data['merged_into_id']!,
          _mergedIntoIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $CategoryTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $CategoryTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $CategoryTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      nameKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_key'],
      ),
      kind: $CategoryTableTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      nature: $CategoryTableTable.$converternature.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}nature'],
        )!,
      ),
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      colour: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}colour'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      systemKey: $CategoryTableTable.$convertersystemKeyn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}system_key'],
        ),
      ),
      archivedAt: $CategoryTableTable.$converterarchivedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}archived_at'],
        ),
      ),
      seedKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}seed_key'],
      ),
      mergedIntoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}merged_into_id'],
      ),
    );
  }

  @override
  $CategoryTableTable createAlias(String alias) {
    return $CategoryTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<CategoryKind, String> $converterkind =
      const EnumConverter(CategoryKind.values);
  static TypeConverter<CategoryNature, String> $converternature =
      const EnumConverter(CategoryNature.values);
  static TypeConverter<SystemCategory, String> $convertersystemKey =
      const EnumConverter(SystemCategory.values);
  static TypeConverter<SystemCategory?, String?> $convertersystemKeyn =
      NullAwareTypeConverter.wrap($convertersystemKey);
  static TypeConverter<DateTime, int> $converterarchivedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterarchivedAtn =
      NullAwareTypeConverter.wrap($converterarchivedAt);
  @override
  bool get isStrict => true;
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? parentId;
  final String name;
  final String? nameKey;
  final CategoryKind kind;
  final CategoryNature nature;
  final String icon;
  final String colour;
  final int sortOrder;
  final SystemCategory? systemKey;
  final DateTime? archivedAt;
  final String? seedKey;
  final String? mergedIntoId;
  const CategoryRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.parentId,
    required this.name,
    this.nameKey,
    required this.kind,
    required this.nature,
    required this.icon,
    required this.colour,
    required this.sortOrder,
    this.systemKey,
    this.archivedAt,
    this.seedKey,
    this.mergedIntoId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $CategoryTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $CategoryTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $CategoryTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || nameKey != null) {
      map['name_key'] = Variable<String>(nameKey);
    }
    {
      map['kind'] = Variable<String>(
        $CategoryTableTable.$converterkind.toSql(kind),
      );
    }
    {
      map['nature'] = Variable<String>(
        $CategoryTableTable.$converternature.toSql(nature),
      );
    }
    map['icon'] = Variable<String>(icon);
    map['colour'] = Variable<String>(colour);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || systemKey != null) {
      map['system_key'] = Variable<String>(
        $CategoryTableTable.$convertersystemKeyn.toSql(systemKey),
      );
    }
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(
        $CategoryTableTable.$converterarchivedAtn.toSql(archivedAt),
      );
    }
    if (!nullToAbsent || seedKey != null) {
      map['seed_key'] = Variable<String>(seedKey);
    }
    if (!nullToAbsent || mergedIntoId != null) {
      map['merged_into_id'] = Variable<String>(mergedIntoId);
    }
    return map;
  }

  CategoryTableCompanion toCompanion(bool nullToAbsent) {
    return CategoryTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      name: Value(name),
      nameKey: nameKey == null && nullToAbsent
          ? const Value.absent()
          : Value(nameKey),
      kind: Value(kind),
      nature: Value(nature),
      icon: Value(icon),
      colour: Value(colour),
      sortOrder: Value(sortOrder),
      systemKey: systemKey == null && nullToAbsent
          ? const Value.absent()
          : Value(systemKey),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
      seedKey: seedKey == null && nullToAbsent
          ? const Value.absent()
          : Value(seedKey),
      mergedIntoId: mergedIntoId == null && nullToAbsent
          ? const Value.absent()
          : Value(mergedIntoId),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      name: serializer.fromJson<String>(json['name']),
      nameKey: serializer.fromJson<String?>(json['nameKey']),
      kind: serializer.fromJson<CategoryKind>(json['kind']),
      nature: serializer.fromJson<CategoryNature>(json['nature']),
      icon: serializer.fromJson<String>(json['icon']),
      colour: serializer.fromJson<String>(json['colour']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      systemKey: serializer.fromJson<SystemCategory?>(json['systemKey']),
      archivedAt: serializer.fromJson<DateTime?>(json['archivedAt']),
      seedKey: serializer.fromJson<String?>(json['seedKey']),
      mergedIntoId: serializer.fromJson<String?>(json['mergedIntoId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'parentId': serializer.toJson<String?>(parentId),
      'name': serializer.toJson<String>(name),
      'nameKey': serializer.toJson<String?>(nameKey),
      'kind': serializer.toJson<CategoryKind>(kind),
      'nature': serializer.toJson<CategoryNature>(nature),
      'icon': serializer.toJson<String>(icon),
      'colour': serializer.toJson<String>(colour),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'systemKey': serializer.toJson<SystemCategory?>(systemKey),
      'archivedAt': serializer.toJson<DateTime?>(archivedAt),
      'seedKey': serializer.toJson<String?>(seedKey),
      'mergedIntoId': serializer.toJson<String?>(mergedIntoId),
    };
  }

  CategoryRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<String?> parentId = const Value.absent(),
    String? name,
    Value<String?> nameKey = const Value.absent(),
    CategoryKind? kind,
    CategoryNature? nature,
    String? icon,
    String? colour,
    int? sortOrder,
    Value<SystemCategory?> systemKey = const Value.absent(),
    Value<DateTime?> archivedAt = const Value.absent(),
    Value<String?> seedKey = const Value.absent(),
    Value<String?> mergedIntoId = const Value.absent(),
  }) => CategoryRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    parentId: parentId.present ? parentId.value : this.parentId,
    name: name ?? this.name,
    nameKey: nameKey.present ? nameKey.value : this.nameKey,
    kind: kind ?? this.kind,
    nature: nature ?? this.nature,
    icon: icon ?? this.icon,
    colour: colour ?? this.colour,
    sortOrder: sortOrder ?? this.sortOrder,
    systemKey: systemKey.present ? systemKey.value : this.systemKey,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
    seedKey: seedKey.present ? seedKey.value : this.seedKey,
    mergedIntoId: mergedIntoId.present ? mergedIntoId.value : this.mergedIntoId,
  );
  CategoryRow copyWithCompanion(CategoryTableCompanion data) {
    return CategoryRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      name: data.name.present ? data.name.value : this.name,
      nameKey: data.nameKey.present ? data.nameKey.value : this.nameKey,
      kind: data.kind.present ? data.kind.value : this.kind,
      nature: data.nature.present ? data.nature.value : this.nature,
      icon: data.icon.present ? data.icon.value : this.icon,
      colour: data.colour.present ? data.colour.value : this.colour,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      systemKey: data.systemKey.present ? data.systemKey.value : this.systemKey,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
      seedKey: data.seedKey.present ? data.seedKey.value : this.seedKey,
      mergedIntoId: data.mergedIntoId.present
          ? data.mergedIntoId.value
          : this.mergedIntoId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('parentId: $parentId, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('kind: $kind, ')
          ..write('nature: $nature, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('systemKey: $systemKey, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('seedKey: $seedKey, ')
          ..write('mergedIntoId: $mergedIntoId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    parentId,
    name,
    nameKey,
    kind,
    nature,
    icon,
    colour,
    sortOrder,
    systemKey,
    archivedAt,
    seedKey,
    mergedIntoId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.parentId == this.parentId &&
          other.name == this.name &&
          other.nameKey == this.nameKey &&
          other.kind == this.kind &&
          other.nature == this.nature &&
          other.icon == this.icon &&
          other.colour == this.colour &&
          other.sortOrder == this.sortOrder &&
          other.systemKey == this.systemKey &&
          other.archivedAt == this.archivedAt &&
          other.seedKey == this.seedKey &&
          other.mergedIntoId == this.mergedIntoId);
}

class CategoryTableCompanion extends UpdateCompanion<CategoryRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String?> parentId;
  final Value<String> name;
  final Value<String?> nameKey;
  final Value<CategoryKind> kind;
  final Value<CategoryNature> nature;
  final Value<String> icon;
  final Value<String> colour;
  final Value<int> sortOrder;
  final Value<SystemCategory?> systemKey;
  final Value<DateTime?> archivedAt;
  final Value<String?> seedKey;
  final Value<String?> mergedIntoId;
  final Value<int> rowid;
  const CategoryTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.parentId = const Value.absent(),
    this.name = const Value.absent(),
    this.nameKey = const Value.absent(),
    this.kind = const Value.absent(),
    this.nature = const Value.absent(),
    this.icon = const Value.absent(),
    this.colour = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.systemKey = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.seedKey = const Value.absent(),
    this.mergedIntoId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoryTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.parentId = const Value.absent(),
    required String name,
    this.nameKey = const Value.absent(),
    required CategoryKind kind,
    required CategoryNature nature,
    required String icon,
    required String colour,
    required int sortOrder,
    this.systemKey = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.seedKey = const Value.absent(),
    this.mergedIntoId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       name = Value(name),
       kind = Value(kind),
       nature = Value(nature),
       icon = Value(icon),
       colour = Value(colour),
       sortOrder = Value(sortOrder);
  static Insertable<CategoryRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? parentId,
    Expression<String>? name,
    Expression<String>? nameKey,
    Expression<String>? kind,
    Expression<String>? nature,
    Expression<String>? icon,
    Expression<String>? colour,
    Expression<int>? sortOrder,
    Expression<String>? systemKey,
    Expression<int>? archivedAt,
    Expression<String>? seedKey,
    Expression<String>? mergedIntoId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (parentId != null) 'parent_id': parentId,
      if (name != null) 'name': name,
      if (nameKey != null) 'name_key': nameKey,
      if (kind != null) 'kind': kind,
      if (nature != null) 'nature': nature,
      if (icon != null) 'icon': icon,
      if (colour != null) 'colour': colour,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (systemKey != null) 'system_key': systemKey,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (seedKey != null) 'seed_key': seedKey,
      if (mergedIntoId != null) 'merged_into_id': mergedIntoId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoryTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String?>? parentId,
    Value<String>? name,
    Value<String?>? nameKey,
    Value<CategoryKind>? kind,
    Value<CategoryNature>? nature,
    Value<String>? icon,
    Value<String>? colour,
    Value<int>? sortOrder,
    Value<SystemCategory?>? systemKey,
    Value<DateTime?>? archivedAt,
    Value<String?>? seedKey,
    Value<String?>? mergedIntoId,
    Value<int>? rowid,
  }) {
    return CategoryTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      parentId: parentId ?? this.parentId,
      name: name ?? this.name,
      nameKey: nameKey ?? this.nameKey,
      kind: kind ?? this.kind,
      nature: nature ?? this.nature,
      icon: icon ?? this.icon,
      colour: colour ?? this.colour,
      sortOrder: sortOrder ?? this.sortOrder,
      systemKey: systemKey ?? this.systemKey,
      archivedAt: archivedAt ?? this.archivedAt,
      seedKey: seedKey ?? this.seedKey,
      mergedIntoId: mergedIntoId ?? this.mergedIntoId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $CategoryTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $CategoryTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $CategoryTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (nameKey.present) {
      map['name_key'] = Variable<String>(nameKey.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $CategoryTableTable.$converterkind.toSql(kind.value),
      );
    }
    if (nature.present) {
      map['nature'] = Variable<String>(
        $CategoryTableTable.$converternature.toSql(nature.value),
      );
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (colour.present) {
      map['colour'] = Variable<String>(colour.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (systemKey.present) {
      map['system_key'] = Variable<String>(
        $CategoryTableTable.$convertersystemKeyn.toSql(systemKey.value),
      );
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(
        $CategoryTableTable.$converterarchivedAtn.toSql(archivedAt.value),
      );
    }
    if (seedKey.present) {
      map['seed_key'] = Variable<String>(seedKey.value);
    }
    if (mergedIntoId.present) {
      map['merged_into_id'] = Variable<String>(mergedIntoId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoryTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('parentId: $parentId, ')
          ..write('name: $name, ')
          ..write('nameKey: $nameKey, ')
          ..write('kind: $kind, ')
          ..write('nature: $nature, ')
          ..write('icon: $icon, ')
          ..write('colour: $colour, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('systemKey: $systemKey, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('seedKey: $seedKey, ')
          ..write('mergedIntoId: $mergedIntoId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PayeeTableTable extends PayeeTable
    with TableInfo<$PayeeTableTable, PayeeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PayeeTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PayeeTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PayeeTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PayeeTableTable.$converterdeletedAtn);
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultCategoryIdMeta = const VerificationMeta(
    'defaultCategoryId',
  );
  @override
  late final GeneratedColumn<String> defaultCategoryId =
      GeneratedColumn<String>(
        'default_category_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES category (id)',
        ),
      );
  static const VerificationMeta _cancelUrlMeta = const VerificationMeta(
    'cancelUrl',
  );
  @override
  late final GeneratedColumn<String> cancelUrl = GeneratedColumn<String>(
    'cancel_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cancelNotesMeta = const VerificationMeta(
    'cancelNotes',
  );
  @override
  late final GeneratedColumn<String> cancelNotes = GeneratedColumn<String>(
    'cancel_notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _declinedCategoryIdsMeta =
      const VerificationMeta('declinedCategoryIds');
  @override
  late final GeneratedColumn<String> declinedCategoryIds =
      GeneratedColumn<String>(
        'declined_category_ids',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    displayName,
    defaultCategoryId,
    cancelUrl,
    cancelNotes,
    declinedCategoryIds,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payee';
  @override
  VerificationContext validateIntegrity(
    Insertable<PayeeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('default_category_id')) {
      context.handle(
        _defaultCategoryIdMeta,
        defaultCategoryId.isAcceptableOrUnknown(
          data['default_category_id']!,
          _defaultCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('cancel_url')) {
      context.handle(
        _cancelUrlMeta,
        cancelUrl.isAcceptableOrUnknown(data['cancel_url']!, _cancelUrlMeta),
      );
    }
    if (data.containsKey('cancel_notes')) {
      context.handle(
        _cancelNotesMeta,
        cancelNotes.isAcceptableOrUnknown(
          data['cancel_notes']!,
          _cancelNotesMeta,
        ),
      );
    }
    if (data.containsKey('declined_category_ids')) {
      context.handle(
        _declinedCategoryIdsMeta,
        declinedCategoryIds.isAcceptableOrUnknown(
          data['declined_category_ids']!,
          _declinedCategoryIdsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PayeeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PayeeRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $PayeeTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $PayeeTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $PayeeTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      defaultCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_category_id'],
      ),
      cancelUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cancel_url'],
      ),
      cancelNotes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cancel_notes'],
      ),
      declinedCategoryIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}declined_category_ids'],
      ),
    );
  }

  @override
  $PayeeTableTable createAlias(String alias) {
    return $PayeeTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class PayeeRow extends DataClass implements Insertable<PayeeRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String displayName;
  final String? defaultCategoryId;
  final String? cancelUrl;
  final String? cancelNotes;
  final String? declinedCategoryIds;
  const PayeeRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.displayName,
    this.defaultCategoryId,
    this.cancelUrl,
    this.cancelNotes,
    this.declinedCategoryIds,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $PayeeTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $PayeeTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $PayeeTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || defaultCategoryId != null) {
      map['default_category_id'] = Variable<String>(defaultCategoryId);
    }
    if (!nullToAbsent || cancelUrl != null) {
      map['cancel_url'] = Variable<String>(cancelUrl);
    }
    if (!nullToAbsent || cancelNotes != null) {
      map['cancel_notes'] = Variable<String>(cancelNotes);
    }
    if (!nullToAbsent || declinedCategoryIds != null) {
      map['declined_category_ids'] = Variable<String>(declinedCategoryIds);
    }
    return map;
  }

  PayeeTableCompanion toCompanion(bool nullToAbsent) {
    return PayeeTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      displayName: Value(displayName),
      defaultCategoryId: defaultCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultCategoryId),
      cancelUrl: cancelUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(cancelUrl),
      cancelNotes: cancelNotes == null && nullToAbsent
          ? const Value.absent()
          : Value(cancelNotes),
      declinedCategoryIds: declinedCategoryIds == null && nullToAbsent
          ? const Value.absent()
          : Value(declinedCategoryIds),
    );
  }

  factory PayeeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PayeeRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      displayName: serializer.fromJson<String>(json['displayName']),
      defaultCategoryId: serializer.fromJson<String?>(
        json['defaultCategoryId'],
      ),
      cancelUrl: serializer.fromJson<String?>(json['cancelUrl']),
      cancelNotes: serializer.fromJson<String?>(json['cancelNotes']),
      declinedCategoryIds: serializer.fromJson<String?>(
        json['declinedCategoryIds'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'displayName': serializer.toJson<String>(displayName),
      'defaultCategoryId': serializer.toJson<String?>(defaultCategoryId),
      'cancelUrl': serializer.toJson<String?>(cancelUrl),
      'cancelNotes': serializer.toJson<String?>(cancelNotes),
      'declinedCategoryIds': serializer.toJson<String?>(declinedCategoryIds),
    };
  }

  PayeeRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? displayName,
    Value<String?> defaultCategoryId = const Value.absent(),
    Value<String?> cancelUrl = const Value.absent(),
    Value<String?> cancelNotes = const Value.absent(),
    Value<String?> declinedCategoryIds = const Value.absent(),
  }) => PayeeRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    displayName: displayName ?? this.displayName,
    defaultCategoryId: defaultCategoryId.present
        ? defaultCategoryId.value
        : this.defaultCategoryId,
    cancelUrl: cancelUrl.present ? cancelUrl.value : this.cancelUrl,
    cancelNotes: cancelNotes.present ? cancelNotes.value : this.cancelNotes,
    declinedCategoryIds: declinedCategoryIds.present
        ? declinedCategoryIds.value
        : this.declinedCategoryIds,
  );
  PayeeRow copyWithCompanion(PayeeTableCompanion data) {
    return PayeeRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      defaultCategoryId: data.defaultCategoryId.present
          ? data.defaultCategoryId.value
          : this.defaultCategoryId,
      cancelUrl: data.cancelUrl.present ? data.cancelUrl.value : this.cancelUrl,
      cancelNotes: data.cancelNotes.present
          ? data.cancelNotes.value
          : this.cancelNotes,
      declinedCategoryIds: data.declinedCategoryIds.present
          ? data.declinedCategoryIds.value
          : this.declinedCategoryIds,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PayeeRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('displayName: $displayName, ')
          ..write('defaultCategoryId: $defaultCategoryId, ')
          ..write('cancelUrl: $cancelUrl, ')
          ..write('cancelNotes: $cancelNotes, ')
          ..write('declinedCategoryIds: $declinedCategoryIds')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    displayName,
    defaultCategoryId,
    cancelUrl,
    cancelNotes,
    declinedCategoryIds,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PayeeRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.displayName == this.displayName &&
          other.defaultCategoryId == this.defaultCategoryId &&
          other.cancelUrl == this.cancelUrl &&
          other.cancelNotes == this.cancelNotes &&
          other.declinedCategoryIds == this.declinedCategoryIds);
}

class PayeeTableCompanion extends UpdateCompanion<PayeeRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> displayName;
  final Value<String?> defaultCategoryId;
  final Value<String?> cancelUrl;
  final Value<String?> cancelNotes;
  final Value<String?> declinedCategoryIds;
  final Value<int> rowid;
  const PayeeTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.displayName = const Value.absent(),
    this.defaultCategoryId = const Value.absent(),
    this.cancelUrl = const Value.absent(),
    this.cancelNotes = const Value.absent(),
    this.declinedCategoryIds = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PayeeTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String displayName,
    this.defaultCategoryId = const Value.absent(),
    this.cancelUrl = const Value.absent(),
    this.cancelNotes = const Value.absent(),
    this.declinedCategoryIds = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       displayName = Value(displayName);
  static Insertable<PayeeRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? displayName,
    Expression<String>? defaultCategoryId,
    Expression<String>? cancelUrl,
    Expression<String>? cancelNotes,
    Expression<String>? declinedCategoryIds,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (displayName != null) 'display_name': displayName,
      if (defaultCategoryId != null) 'default_category_id': defaultCategoryId,
      if (cancelUrl != null) 'cancel_url': cancelUrl,
      if (cancelNotes != null) 'cancel_notes': cancelNotes,
      if (declinedCategoryIds != null)
        'declined_category_ids': declinedCategoryIds,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PayeeTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? displayName,
    Value<String?>? defaultCategoryId,
    Value<String?>? cancelUrl,
    Value<String?>? cancelNotes,
    Value<String?>? declinedCategoryIds,
    Value<int>? rowid,
  }) {
    return PayeeTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      displayName: displayName ?? this.displayName,
      defaultCategoryId: defaultCategoryId ?? this.defaultCategoryId,
      cancelUrl: cancelUrl ?? this.cancelUrl,
      cancelNotes: cancelNotes ?? this.cancelNotes,
      declinedCategoryIds: declinedCategoryIds ?? this.declinedCategoryIds,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $PayeeTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $PayeeTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $PayeeTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (defaultCategoryId.present) {
      map['default_category_id'] = Variable<String>(defaultCategoryId.value);
    }
    if (cancelUrl.present) {
      map['cancel_url'] = Variable<String>(cancelUrl.value);
    }
    if (cancelNotes.present) {
      map['cancel_notes'] = Variable<String>(cancelNotes.value);
    }
    if (declinedCategoryIds.present) {
      map['declined_category_ids'] = Variable<String>(
        declinedCategoryIds.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PayeeTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('displayName: $displayName, ')
          ..write('defaultCategoryId: $defaultCategoryId, ')
          ..write('cancelUrl: $cancelUrl, ')
          ..write('cancelNotes: $cancelNotes, ')
          ..write('declinedCategoryIds: $declinedCategoryIds, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PayeeAliasTableTable extends PayeeAliasTable
    with TableInfo<$PayeeAliasTableTable, PayeeAliasRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PayeeAliasTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PayeeAliasTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PayeeAliasTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($PayeeAliasTableTable.$converterdeletedAtn);
  static const VerificationMeta _payeeIdMeta = const VerificationMeta(
    'payeeId',
  );
  @override
  late final GeneratedColumn<String> payeeId = GeneratedColumn<String>(
    'payee_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payee (id)',
    ),
  );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AliasMatch, String> matchKind =
      GeneratedColumn<String>(
        'match_kind',
        aliasedName,
        false,
        check: () => matchKind.isIn(const ['exact', 'prefix', 'contains']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AliasMatch>($PayeeAliasTableTable.$convertermatchKind);
  @override
  late final GeneratedColumnWithTypeConverter<AliasOrigin, String> origin =
      GeneratedColumn<String>(
        'origin',
        aliasedName,
        false,
        check: () => origin.isIn(const ['user', 'learned']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<AliasOrigin>($PayeeAliasTableTable.$converterorigin);
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    payeeId,
    pattern,
    matchKind,
    origin,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'payee_alias';
  @override
  VerificationContext validateIntegrity(
    Insertable<PayeeAliasRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payee_id')) {
      context.handle(
        _payeeIdMeta,
        payeeId.isAcceptableOrUnknown(data['payee_id']!, _payeeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_payeeIdMeta);
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PayeeAliasRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PayeeAliasRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $PayeeAliasTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $PayeeAliasTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $PayeeAliasTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      payeeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_id'],
      )!,
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      matchKind: $PayeeAliasTableTable.$convertermatchKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}match_kind'],
        )!,
      ),
      origin: $PayeeAliasTableTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
    );
  }

  @override
  $PayeeAliasTableTable createAlias(String alias) {
    return $PayeeAliasTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<AliasMatch, String> $convertermatchKind =
      const EnumConverter(AliasMatch.values);
  static TypeConverter<AliasOrigin, String> $converterorigin =
      const EnumConverter(AliasOrigin.values);
  @override
  bool get isStrict => true;
}

class PayeeAliasRow extends DataClass implements Insertable<PayeeAliasRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String payeeId;
  final String pattern;
  final AliasMatch matchKind;
  final AliasOrigin origin;
  const PayeeAliasRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.payeeId,
    required this.pattern,
    required this.matchKind,
    required this.origin,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $PayeeAliasTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $PayeeAliasTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $PayeeAliasTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['payee_id'] = Variable<String>(payeeId);
    map['pattern'] = Variable<String>(pattern);
    {
      map['match_kind'] = Variable<String>(
        $PayeeAliasTableTable.$convertermatchKind.toSql(matchKind),
      );
    }
    {
      map['origin'] = Variable<String>(
        $PayeeAliasTableTable.$converterorigin.toSql(origin),
      );
    }
    return map;
  }

  PayeeAliasTableCompanion toCompanion(bool nullToAbsent) {
    return PayeeAliasTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      payeeId: Value(payeeId),
      pattern: Value(pattern),
      matchKind: Value(matchKind),
      origin: Value(origin),
    );
  }

  factory PayeeAliasRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PayeeAliasRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      payeeId: serializer.fromJson<String>(json['payeeId']),
      pattern: serializer.fromJson<String>(json['pattern']),
      matchKind: serializer.fromJson<AliasMatch>(json['matchKind']),
      origin: serializer.fromJson<AliasOrigin>(json['origin']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'payeeId': serializer.toJson<String>(payeeId),
      'pattern': serializer.toJson<String>(pattern),
      'matchKind': serializer.toJson<AliasMatch>(matchKind),
      'origin': serializer.toJson<AliasOrigin>(origin),
    };
  }

  PayeeAliasRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? payeeId,
    String? pattern,
    AliasMatch? matchKind,
    AliasOrigin? origin,
  }) => PayeeAliasRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    payeeId: payeeId ?? this.payeeId,
    pattern: pattern ?? this.pattern,
    matchKind: matchKind ?? this.matchKind,
    origin: origin ?? this.origin,
  );
  PayeeAliasRow copyWithCompanion(PayeeAliasTableCompanion data) {
    return PayeeAliasRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      payeeId: data.payeeId.present ? data.payeeId.value : this.payeeId,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      matchKind: data.matchKind.present ? data.matchKind.value : this.matchKind,
      origin: data.origin.present ? data.origin.value : this.origin,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PayeeAliasRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('payeeId: $payeeId, ')
          ..write('pattern: $pattern, ')
          ..write('matchKind: $matchKind, ')
          ..write('origin: $origin')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    payeeId,
    pattern,
    matchKind,
    origin,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PayeeAliasRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.payeeId == this.payeeId &&
          other.pattern == this.pattern &&
          other.matchKind == this.matchKind &&
          other.origin == this.origin);
}

class PayeeAliasTableCompanion extends UpdateCompanion<PayeeAliasRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> payeeId;
  final Value<String> pattern;
  final Value<AliasMatch> matchKind;
  final Value<AliasOrigin> origin;
  final Value<int> rowid;
  const PayeeAliasTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.payeeId = const Value.absent(),
    this.pattern = const Value.absent(),
    this.matchKind = const Value.absent(),
    this.origin = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PayeeAliasTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String payeeId,
    required String pattern,
    required AliasMatch matchKind,
    required AliasOrigin origin,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       payeeId = Value(payeeId),
       pattern = Value(pattern),
       matchKind = Value(matchKind),
       origin = Value(origin);
  static Insertable<PayeeAliasRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? payeeId,
    Expression<String>? pattern,
    Expression<String>? matchKind,
    Expression<String>? origin,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (payeeId != null) 'payee_id': payeeId,
      if (pattern != null) 'pattern': pattern,
      if (matchKind != null) 'match_kind': matchKind,
      if (origin != null) 'origin': origin,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PayeeAliasTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? payeeId,
    Value<String>? pattern,
    Value<AliasMatch>? matchKind,
    Value<AliasOrigin>? origin,
    Value<int>? rowid,
  }) {
    return PayeeAliasTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      payeeId: payeeId ?? this.payeeId,
      pattern: pattern ?? this.pattern,
      matchKind: matchKind ?? this.matchKind,
      origin: origin ?? this.origin,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $PayeeAliasTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $PayeeAliasTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $PayeeAliasTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (payeeId.present) {
      map['payee_id'] = Variable<String>(payeeId.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (matchKind.present) {
      map['match_kind'] = Variable<String>(
        $PayeeAliasTableTable.$convertermatchKind.toSql(matchKind.value),
      );
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $PayeeAliasTableTable.$converterorigin.toSql(origin.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PayeeAliasTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('payeeId: $payeeId, ')
          ..write('pattern: $pattern, ')
          ..write('matchKind: $matchKind, ')
          ..write('origin: $origin, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionTableTable extends TransactionTable
    with TableInfo<$TransactionTableTable, TransactionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TransactionTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TransactionTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TransactionTableTable.$converterdeletedAtn);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> date =
      GeneratedColumn<String>(
        'date',
        aliasedName,
        false,
        check: () => isDay(date),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($TransactionTableTable.$converterdate);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> occurredAt =
      GeneratedColumn<int>(
        'occurred_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TransactionTableTable.$converteroccurredAtn);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> bookedOn =
      GeneratedColumn<String>(
        'booked_on',
        aliasedName,
        true,
        check: () => isDay(bookedOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($TransactionTableTable.$converterbookedOnn);
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _originalAmountMinorMeta =
      const VerificationMeta('originalAmountMinor');
  @override
  late final GeneratedColumn<int> originalAmountMinor = GeneratedColumn<int>(
    'original_amount_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originalCurrencyMeta = const VerificationMeta(
    'originalCurrency',
  );
  @override
  late final GeneratedColumn<String> originalCurrency = GeneratedColumn<String>(
    'original_currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _fxRateMeta = const VerificationMeta('fxRate');
  @override
  late final GeneratedColumn<String> fxRate = GeneratedColumn<String>(
    'fx_rate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FxSource?, String> fxSource =
      GeneratedColumn<String>(
        'fx_source',
        aliasedName,
        true,
        check: () => fxSource.isIn(const [
          'statement',
          'network',
          'reference',
          'derived',
          'user',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<FxSource?>($TransactionTableTable.$converterfxSourcen);
  @override
  late final GeneratedColumnWithTypeConverter<FxStatus, String> fxStatus =
      GeneratedColumn<String>(
        'fx_status',
        aliasedName,
        false,
        check: () => fxStatus.isIn(const [
          'none',
          'estimated',
          'realised',
          'unconverted',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FxStatus>($TransactionTableTable.$converterfxStatus);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> fxRateDate =
      GeneratedColumn<String>(
        'fx_rate_date',
        aliasedName,
        true,
        check: () => isDay(fxRateDate),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($TransactionTableTable.$converterfxRateDaten);
  static const VerificationMeta _referenceRateIdMeta = const VerificationMeta(
    'referenceRateId',
  );
  @override
  late final GeneratedColumn<String> referenceRateId = GeneratedColumn<String>(
    'reference_rate_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feeOfIdMeta = const VerificationMeta(
    'feeOfId',
  );
  @override
  late final GeneratedColumn<String> feeOfId = GeneratedColumn<String>(
    'fee_of_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _restOfIdMeta = const VerificationMeta(
    'restOfId',
  );
  @override
  late final GeneratedColumn<String> restOfId = GeneratedColumn<String>(
    'rest_of_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _payeeIdMeta = const VerificationMeta(
    'payeeId',
  );
  @override
  late final GeneratedColumn<String> payeeId = GeneratedColumn<String>(
    'payee_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payee (id)',
    ),
  );
  static const VerificationMeta _descriptionRawMeta = const VerificationMeta(
    'descriptionRaw',
  );
  @override
  late final GeneratedColumn<String> descriptionRaw = GeneratedColumn<String>(
    'description_raw',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<EntryStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        check: () => status.isIn(const ['pending', 'cleared', 'reconciled']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntryStatus>($TransactionTableTable.$converterstatus);
  @override
  late final GeneratedColumnWithTypeConverter<EntrySource, String> source =
      GeneratedColumn<String>(
        'source',
        aliasedName,
        false,
        check: () => source.isIn(const [
          'manual',
          'import',
          'migration',
          'notification',
          'sms_notification',
          'receipt',
          'voice',
          'share',
          'pdf_statement',
          'bank',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<EntrySource>($TransactionTableTable.$convertersource);
  static const VerificationMeta _isHistoryMeta = const VerificationMeta(
    'isHistory',
  );
  @override
  late final GeneratedColumn<bool> isHistory = GeneratedColumn<bool>(
    'is_history',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_history" IN (0, 1))',
    ),
  );
  static const VerificationMeta _importBatchIdMeta = const VerificationMeta(
    'importBatchId',
  );
  @override
  late final GeneratedColumn<String> importBatchId = GeneratedColumn<String>(
    'import_batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _importHashMeta = const VerificationMeta(
    'importHash',
  );
  @override
  late final GeneratedColumn<String> importHash = GeneratedColumn<String>(
    'import_hash',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _externalRefMeta = const VerificationMeta(
    'externalRef',
  );
  @override
  late final GeneratedColumn<String> externalRef = GeneratedColumn<String>(
    'external_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _balanceAfterMinorMeta = const VerificationMeta(
    'balanceAfterMinor',
  );
  @override
  late final GeneratedColumn<int> balanceAfterMinor = GeneratedColumn<int>(
    'balance_after_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _transferPeerIdMeta = const VerificationMeta(
    'transferPeerId',
  );
  @override
  late final GeneratedColumn<String> transferPeerId = GeneratedColumn<String>(
    'transfer_peer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id) DEFERRABLE INITIALLY DEFERRED',
    ),
  );
  static const VerificationMeta _jurisdictionOverrideMeta =
      const VerificationMeta('jurisdictionOverride');
  @override
  late final GeneratedColumn<String> jurisdictionOverride =
      GeneratedColumn<String>(
        'jurisdiction_override',
        aliasedName,
        true,
        check: () => isCountryCode(jurisdictionOverride),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _isReimbursableMeta = const VerificationMeta(
    'isReimbursable',
  );
  @override
  late final GeneratedColumn<bool> isReimbursable = GeneratedColumn<bool>(
    'is_reimbursable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_reimbursable" IN (0, 1))',
    ),
  );
  static const VerificationMeta _isOccasionalMeta = const VerificationMeta(
    'isOccasional',
  );
  @override
  late final GeneratedColumn<bool> isOccasional = GeneratedColumn<bool>(
    'is_occasional',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_occasional" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> expiresOn =
      GeneratedColumn<String>(
        'expires_on',
        aliasedName,
        true,
        check: () => isDay(expiresOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($TransactionTableTable.$converterexpiresOnn);
  static const VerificationMeta _repaysTransactionIdMeta =
      const VerificationMeta('repaysTransactionId');
  @override
  late final GeneratedColumn<String> repaysTransactionId =
      GeneratedColumn<String>(
        'repays_transaction_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES "transaction" (id)',
        ),
      );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    accountId,
    date,
    occurredAt,
    bookedOn,
    amountMinor,
    currency,
    originalAmountMinor,
    originalCurrency,
    fxRate,
    fxSource,
    fxStatus,
    fxRateDate,
    referenceRateId,
    feeOfId,
    restOfId,
    payeeId,
    descriptionRaw,
    note,
    searchText,
    status,
    source,
    isHistory,
    importBatchId,
    importHash,
    externalRef,
    balanceAfterMinor,
    transferPeerId,
    jurisdictionOverride,
    isReimbursable,
    isOccasional,
    expiresOn,
    repaysTransactionId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('original_amount_minor')) {
      context.handle(
        _originalAmountMinorMeta,
        originalAmountMinor.isAcceptableOrUnknown(
          data['original_amount_minor']!,
          _originalAmountMinorMeta,
        ),
      );
    }
    if (data.containsKey('original_currency')) {
      context.handle(
        _originalCurrencyMeta,
        originalCurrency.isAcceptableOrUnknown(
          data['original_currency']!,
          _originalCurrencyMeta,
        ),
      );
    }
    if (data.containsKey('fx_rate')) {
      context.handle(
        _fxRateMeta,
        fxRate.isAcceptableOrUnknown(data['fx_rate']!, _fxRateMeta),
      );
    }
    if (data.containsKey('reference_rate_id')) {
      context.handle(
        _referenceRateIdMeta,
        referenceRateId.isAcceptableOrUnknown(
          data['reference_rate_id']!,
          _referenceRateIdMeta,
        ),
      );
    }
    if (data.containsKey('fee_of_id')) {
      context.handle(
        _feeOfIdMeta,
        feeOfId.isAcceptableOrUnknown(data['fee_of_id']!, _feeOfIdMeta),
      );
    }
    if (data.containsKey('rest_of_id')) {
      context.handle(
        _restOfIdMeta,
        restOfId.isAcceptableOrUnknown(data['rest_of_id']!, _restOfIdMeta),
      );
    }
    if (data.containsKey('payee_id')) {
      context.handle(
        _payeeIdMeta,
        payeeId.isAcceptableOrUnknown(data['payee_id']!, _payeeIdMeta),
      );
    }
    if (data.containsKey('description_raw')) {
      context.handle(
        _descriptionRawMeta,
        descriptionRaw.isAcceptableOrUnknown(
          data['description_raw']!,
          _descriptionRawMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    }
    if (data.containsKey('is_history')) {
      context.handle(
        _isHistoryMeta,
        isHistory.isAcceptableOrUnknown(data['is_history']!, _isHistoryMeta),
      );
    } else if (isInserting) {
      context.missing(_isHistoryMeta);
    }
    if (data.containsKey('import_batch_id')) {
      context.handle(
        _importBatchIdMeta,
        importBatchId.isAcceptableOrUnknown(
          data['import_batch_id']!,
          _importBatchIdMeta,
        ),
      );
    }
    if (data.containsKey('import_hash')) {
      context.handle(
        _importHashMeta,
        importHash.isAcceptableOrUnknown(data['import_hash']!, _importHashMeta),
      );
    }
    if (data.containsKey('external_ref')) {
      context.handle(
        _externalRefMeta,
        externalRef.isAcceptableOrUnknown(
          data['external_ref']!,
          _externalRefMeta,
        ),
      );
    }
    if (data.containsKey('balance_after_minor')) {
      context.handle(
        _balanceAfterMinorMeta,
        balanceAfterMinor.isAcceptableOrUnknown(
          data['balance_after_minor']!,
          _balanceAfterMinorMeta,
        ),
      );
    }
    if (data.containsKey('transfer_peer_id')) {
      context.handle(
        _transferPeerIdMeta,
        transferPeerId.isAcceptableOrUnknown(
          data['transfer_peer_id']!,
          _transferPeerIdMeta,
        ),
      );
    }
    if (data.containsKey('jurisdiction_override')) {
      context.handle(
        _jurisdictionOverrideMeta,
        jurisdictionOverride.isAcceptableOrUnknown(
          data['jurisdiction_override']!,
          _jurisdictionOverrideMeta,
        ),
      );
    }
    if (data.containsKey('is_reimbursable')) {
      context.handle(
        _isReimbursableMeta,
        isReimbursable.isAcceptableOrUnknown(
          data['is_reimbursable']!,
          _isReimbursableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isReimbursableMeta);
    }
    if (data.containsKey('is_occasional')) {
      context.handle(
        _isOccasionalMeta,
        isOccasional.isAcceptableOrUnknown(
          data['is_occasional']!,
          _isOccasionalMeta,
        ),
      );
    }
    if (data.containsKey('repays_transaction_id')) {
      context.handle(
        _repaysTransactionIdMeta,
        repaysTransactionId.isAcceptableOrUnknown(
          data['repays_transaction_id']!,
          _repaysTransactionIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $TransactionTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $TransactionTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $TransactionTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      date: $TransactionTableTable.$converterdate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}date'],
        )!,
      ),
      occurredAt: $TransactionTableTable.$converteroccurredAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}occurred_at'],
        ),
      ),
      bookedOn: $TransactionTableTable.$converterbookedOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}booked_on'],
        ),
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      originalAmountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_amount_minor'],
      ),
      originalCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_currency'],
      ),
      fxRate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fx_rate'],
      ),
      fxSource: $TransactionTableTable.$converterfxSourcen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}fx_source'],
        ),
      ),
      fxStatus: $TransactionTableTable.$converterfxStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}fx_status'],
        )!,
      ),
      fxRateDate: $TransactionTableTable.$converterfxRateDaten.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}fx_rate_date'],
        ),
      ),
      referenceRateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_rate_id'],
      ),
      feeOfId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fee_of_id'],
      ),
      restOfId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rest_of_id'],
      ),
      payeeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_id'],
      ),
      descriptionRaw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description_raw'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      ),
      status: $TransactionTableTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      source: $TransactionTableTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}source'],
        )!,
      ),
      isHistory: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_history'],
      )!,
      importBatchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}import_batch_id'],
      ),
      importHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}import_hash'],
      ),
      externalRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_ref'],
      ),
      balanceAfterMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}balance_after_minor'],
      ),
      transferPeerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_peer_id'],
      ),
      jurisdictionOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jurisdiction_override'],
      ),
      isReimbursable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reimbursable'],
      )!,
      isOccasional: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_occasional'],
      )!,
      expiresOn: $TransactionTableTable.$converterexpiresOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}expires_on'],
        ),
      ),
      repaysTransactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}repays_transaction_id'],
      ),
    );
  }

  @override
  $TransactionTableTable createAlias(String alias) {
    return $TransactionTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $converterdate = const DayConverter();
  static TypeConverter<DateTime, int> $converteroccurredAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converteroccurredAtn =
      NullAwareTypeConverter.wrap($converteroccurredAt);
  static TypeConverter<Day, String> $converterbookedOn = const DayConverter();
  static TypeConverter<Day?, String?> $converterbookedOnn =
      NullAwareTypeConverter.wrap($converterbookedOn);
  static TypeConverter<FxSource, String> $converterfxSource =
      const EnumConverter(FxSource.values);
  static TypeConverter<FxSource?, String?> $converterfxSourcen =
      NullAwareTypeConverter.wrap($converterfxSource);
  static TypeConverter<FxStatus, String> $converterfxStatus =
      const EnumConverter(FxStatus.values);
  static TypeConverter<Day, String> $converterfxRateDate = const DayConverter();
  static TypeConverter<Day?, String?> $converterfxRateDaten =
      NullAwareTypeConverter.wrap($converterfxRateDate);
  static TypeConverter<EntryStatus, String> $converterstatus =
      const EnumConverter(EntryStatus.values);
  static TypeConverter<EntrySource, String> $convertersource =
      const EnumConverter(EntrySource.values);
  static TypeConverter<Day, String> $converterexpiresOn = const DayConverter();
  static TypeConverter<Day?, String?> $converterexpiresOnn =
      NullAwareTypeConverter.wrap($converterexpiresOn);
  @override
  bool get isStrict => true;
}

class TransactionRow extends DataClass implements Insertable<TransactionRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String accountId;
  final Day date;
  final DateTime? occurredAt;
  final Day? bookedOn;
  final int amountMinor;
  final String currency;
  final int? originalAmountMinor;
  final String? originalCurrency;
  final String? fxRate;
  final FxSource? fxSource;
  final FxStatus fxStatus;
  final Day? fxRateDate;
  final String? referenceRateId;
  final String? feeOfId;

  /// On both legs of a transfer: the purchase that it covers a part of
  /// (`LED-014`).
  final String? restOfId;
  final String? payeeId;
  final String? descriptionRaw;
  final String? note;

  /// The note and the bank's text as `foldName` writes them: folding 20,000
  /// rows at each letter typed takes ten times as long as reading them.
  final String? searchText;
  final EntryStatus status;
  final EntrySource source;
  final bool isHistory;
  final String? importBatchId;
  final String? importHash;
  final String? externalRef;
  final int? balanceAfterMinor;

  /// The two legs point at each other, so the link is checked once both are
  /// written.
  final String? transferPeerId;
  final String? jurisdictionOverride;
  final bool isReimbursable;

  /// The user calls this expense occasional (`LED-013`).
  final bool isOccasional;

  /// The last day on which what arrived can be used, or, on money that left, of
  /// what it takes off (`LED-015`).
  final Day? expiresOn;

  /// On money that came in: the purchase it repays (`LED-011`).
  final String? repaysTransactionId;
  const TransactionRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.accountId,
    required this.date,
    this.occurredAt,
    this.bookedOn,
    required this.amountMinor,
    required this.currency,
    this.originalAmountMinor,
    this.originalCurrency,
    this.fxRate,
    this.fxSource,
    required this.fxStatus,
    this.fxRateDate,
    this.referenceRateId,
    this.feeOfId,
    this.restOfId,
    this.payeeId,
    this.descriptionRaw,
    this.note,
    this.searchText,
    required this.status,
    required this.source,
    required this.isHistory,
    this.importBatchId,
    this.importHash,
    this.externalRef,
    this.balanceAfterMinor,
    this.transferPeerId,
    this.jurisdictionOverride,
    required this.isReimbursable,
    required this.isOccasional,
    this.expiresOn,
    this.repaysTransactionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $TransactionTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $TransactionTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $TransactionTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['account_id'] = Variable<String>(accountId);
    {
      map['date'] = Variable<String>(
        $TransactionTableTable.$converterdate.toSql(date),
      );
    }
    if (!nullToAbsent || occurredAt != null) {
      map['occurred_at'] = Variable<int>(
        $TransactionTableTable.$converteroccurredAtn.toSql(occurredAt),
      );
    }
    if (!nullToAbsent || bookedOn != null) {
      map['booked_on'] = Variable<String>(
        $TransactionTableTable.$converterbookedOnn.toSql(bookedOn),
      );
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    map['currency'] = Variable<String>(currency);
    if (!nullToAbsent || originalAmountMinor != null) {
      map['original_amount_minor'] = Variable<int>(originalAmountMinor);
    }
    if (!nullToAbsent || originalCurrency != null) {
      map['original_currency'] = Variable<String>(originalCurrency);
    }
    if (!nullToAbsent || fxRate != null) {
      map['fx_rate'] = Variable<String>(fxRate);
    }
    if (!nullToAbsent || fxSource != null) {
      map['fx_source'] = Variable<String>(
        $TransactionTableTable.$converterfxSourcen.toSql(fxSource),
      );
    }
    {
      map['fx_status'] = Variable<String>(
        $TransactionTableTable.$converterfxStatus.toSql(fxStatus),
      );
    }
    if (!nullToAbsent || fxRateDate != null) {
      map['fx_rate_date'] = Variable<String>(
        $TransactionTableTable.$converterfxRateDaten.toSql(fxRateDate),
      );
    }
    if (!nullToAbsent || referenceRateId != null) {
      map['reference_rate_id'] = Variable<String>(referenceRateId);
    }
    if (!nullToAbsent || feeOfId != null) {
      map['fee_of_id'] = Variable<String>(feeOfId);
    }
    if (!nullToAbsent || restOfId != null) {
      map['rest_of_id'] = Variable<String>(restOfId);
    }
    if (!nullToAbsent || payeeId != null) {
      map['payee_id'] = Variable<String>(payeeId);
    }
    if (!nullToAbsent || descriptionRaw != null) {
      map['description_raw'] = Variable<String>(descriptionRaw);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || searchText != null) {
      map['search_text'] = Variable<String>(searchText);
    }
    {
      map['status'] = Variable<String>(
        $TransactionTableTable.$converterstatus.toSql(status),
      );
    }
    {
      map['source'] = Variable<String>(
        $TransactionTableTable.$convertersource.toSql(source),
      );
    }
    map['is_history'] = Variable<bool>(isHistory);
    if (!nullToAbsent || importBatchId != null) {
      map['import_batch_id'] = Variable<String>(importBatchId);
    }
    if (!nullToAbsent || importHash != null) {
      map['import_hash'] = Variable<String>(importHash);
    }
    if (!nullToAbsent || externalRef != null) {
      map['external_ref'] = Variable<String>(externalRef);
    }
    if (!nullToAbsent || balanceAfterMinor != null) {
      map['balance_after_minor'] = Variable<int>(balanceAfterMinor);
    }
    if (!nullToAbsent || transferPeerId != null) {
      map['transfer_peer_id'] = Variable<String>(transferPeerId);
    }
    if (!nullToAbsent || jurisdictionOverride != null) {
      map['jurisdiction_override'] = Variable<String>(jurisdictionOverride);
    }
    map['is_reimbursable'] = Variable<bool>(isReimbursable);
    map['is_occasional'] = Variable<bool>(isOccasional);
    if (!nullToAbsent || expiresOn != null) {
      map['expires_on'] = Variable<String>(
        $TransactionTableTable.$converterexpiresOnn.toSql(expiresOn),
      );
    }
    if (!nullToAbsent || repaysTransactionId != null) {
      map['repays_transaction_id'] = Variable<String>(repaysTransactionId);
    }
    return map;
  }

  TransactionTableCompanion toCompanion(bool nullToAbsent) {
    return TransactionTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      accountId: Value(accountId),
      date: Value(date),
      occurredAt: occurredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(occurredAt),
      bookedOn: bookedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(bookedOn),
      amountMinor: Value(amountMinor),
      currency: Value(currency),
      originalAmountMinor: originalAmountMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(originalAmountMinor),
      originalCurrency: originalCurrency == null && nullToAbsent
          ? const Value.absent()
          : Value(originalCurrency),
      fxRate: fxRate == null && nullToAbsent
          ? const Value.absent()
          : Value(fxRate),
      fxSource: fxSource == null && nullToAbsent
          ? const Value.absent()
          : Value(fxSource),
      fxStatus: Value(fxStatus),
      fxRateDate: fxRateDate == null && nullToAbsent
          ? const Value.absent()
          : Value(fxRateDate),
      referenceRateId: referenceRateId == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceRateId),
      feeOfId: feeOfId == null && nullToAbsent
          ? const Value.absent()
          : Value(feeOfId),
      restOfId: restOfId == null && nullToAbsent
          ? const Value.absent()
          : Value(restOfId),
      payeeId: payeeId == null && nullToAbsent
          ? const Value.absent()
          : Value(payeeId),
      descriptionRaw: descriptionRaw == null && nullToAbsent
          ? const Value.absent()
          : Value(descriptionRaw),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      searchText: searchText == null && nullToAbsent
          ? const Value.absent()
          : Value(searchText),
      status: Value(status),
      source: Value(source),
      isHistory: Value(isHistory),
      importBatchId: importBatchId == null && nullToAbsent
          ? const Value.absent()
          : Value(importBatchId),
      importHash: importHash == null && nullToAbsent
          ? const Value.absent()
          : Value(importHash),
      externalRef: externalRef == null && nullToAbsent
          ? const Value.absent()
          : Value(externalRef),
      balanceAfterMinor: balanceAfterMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(balanceAfterMinor),
      transferPeerId: transferPeerId == null && nullToAbsent
          ? const Value.absent()
          : Value(transferPeerId),
      jurisdictionOverride: jurisdictionOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(jurisdictionOverride),
      isReimbursable: Value(isReimbursable),
      isOccasional: Value(isOccasional),
      expiresOn: expiresOn == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresOn),
      repaysTransactionId: repaysTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(repaysTransactionId),
    );
  }

  factory TransactionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      accountId: serializer.fromJson<String>(json['accountId']),
      date: serializer.fromJson<Day>(json['date']),
      occurredAt: serializer.fromJson<DateTime?>(json['occurredAt']),
      bookedOn: serializer.fromJson<Day?>(json['bookedOn']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      currency: serializer.fromJson<String>(json['currency']),
      originalAmountMinor: serializer.fromJson<int?>(
        json['originalAmountMinor'],
      ),
      originalCurrency: serializer.fromJson<String?>(json['originalCurrency']),
      fxRate: serializer.fromJson<String?>(json['fxRate']),
      fxSource: serializer.fromJson<FxSource?>(json['fxSource']),
      fxStatus: serializer.fromJson<FxStatus>(json['fxStatus']),
      fxRateDate: serializer.fromJson<Day?>(json['fxRateDate']),
      referenceRateId: serializer.fromJson<String?>(json['referenceRateId']),
      feeOfId: serializer.fromJson<String?>(json['feeOfId']),
      restOfId: serializer.fromJson<String?>(json['restOfId']),
      payeeId: serializer.fromJson<String?>(json['payeeId']),
      descriptionRaw: serializer.fromJson<String?>(json['descriptionRaw']),
      note: serializer.fromJson<String?>(json['note']),
      searchText: serializer.fromJson<String?>(json['searchText']),
      status: serializer.fromJson<EntryStatus>(json['status']),
      source: serializer.fromJson<EntrySource>(json['source']),
      isHistory: serializer.fromJson<bool>(json['isHistory']),
      importBatchId: serializer.fromJson<String?>(json['importBatchId']),
      importHash: serializer.fromJson<String?>(json['importHash']),
      externalRef: serializer.fromJson<String?>(json['externalRef']),
      balanceAfterMinor: serializer.fromJson<int?>(json['balanceAfterMinor']),
      transferPeerId: serializer.fromJson<String?>(json['transferPeerId']),
      jurisdictionOverride: serializer.fromJson<String?>(
        json['jurisdictionOverride'],
      ),
      isReimbursable: serializer.fromJson<bool>(json['isReimbursable']),
      isOccasional: serializer.fromJson<bool>(json['isOccasional']),
      expiresOn: serializer.fromJson<Day?>(json['expiresOn']),
      repaysTransactionId: serializer.fromJson<String?>(
        json['repaysTransactionId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'accountId': serializer.toJson<String>(accountId),
      'date': serializer.toJson<Day>(date),
      'occurredAt': serializer.toJson<DateTime?>(occurredAt),
      'bookedOn': serializer.toJson<Day?>(bookedOn),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'currency': serializer.toJson<String>(currency),
      'originalAmountMinor': serializer.toJson<int?>(originalAmountMinor),
      'originalCurrency': serializer.toJson<String?>(originalCurrency),
      'fxRate': serializer.toJson<String?>(fxRate),
      'fxSource': serializer.toJson<FxSource?>(fxSource),
      'fxStatus': serializer.toJson<FxStatus>(fxStatus),
      'fxRateDate': serializer.toJson<Day?>(fxRateDate),
      'referenceRateId': serializer.toJson<String?>(referenceRateId),
      'feeOfId': serializer.toJson<String?>(feeOfId),
      'restOfId': serializer.toJson<String?>(restOfId),
      'payeeId': serializer.toJson<String?>(payeeId),
      'descriptionRaw': serializer.toJson<String?>(descriptionRaw),
      'note': serializer.toJson<String?>(note),
      'searchText': serializer.toJson<String?>(searchText),
      'status': serializer.toJson<EntryStatus>(status),
      'source': serializer.toJson<EntrySource>(source),
      'isHistory': serializer.toJson<bool>(isHistory),
      'importBatchId': serializer.toJson<String?>(importBatchId),
      'importHash': serializer.toJson<String?>(importHash),
      'externalRef': serializer.toJson<String?>(externalRef),
      'balanceAfterMinor': serializer.toJson<int?>(balanceAfterMinor),
      'transferPeerId': serializer.toJson<String?>(transferPeerId),
      'jurisdictionOverride': serializer.toJson<String?>(jurisdictionOverride),
      'isReimbursable': serializer.toJson<bool>(isReimbursable),
      'isOccasional': serializer.toJson<bool>(isOccasional),
      'expiresOn': serializer.toJson<Day?>(expiresOn),
      'repaysTransactionId': serializer.toJson<String?>(repaysTransactionId),
    };
  }

  TransactionRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? accountId,
    Day? date,
    Value<DateTime?> occurredAt = const Value.absent(),
    Value<Day?> bookedOn = const Value.absent(),
    int? amountMinor,
    String? currency,
    Value<int?> originalAmountMinor = const Value.absent(),
    Value<String?> originalCurrency = const Value.absent(),
    Value<String?> fxRate = const Value.absent(),
    Value<FxSource?> fxSource = const Value.absent(),
    FxStatus? fxStatus,
    Value<Day?> fxRateDate = const Value.absent(),
    Value<String?> referenceRateId = const Value.absent(),
    Value<String?> feeOfId = const Value.absent(),
    Value<String?> restOfId = const Value.absent(),
    Value<String?> payeeId = const Value.absent(),
    Value<String?> descriptionRaw = const Value.absent(),
    Value<String?> note = const Value.absent(),
    Value<String?> searchText = const Value.absent(),
    EntryStatus? status,
    EntrySource? source,
    bool? isHistory,
    Value<String?> importBatchId = const Value.absent(),
    Value<String?> importHash = const Value.absent(),
    Value<String?> externalRef = const Value.absent(),
    Value<int?> balanceAfterMinor = const Value.absent(),
    Value<String?> transferPeerId = const Value.absent(),
    Value<String?> jurisdictionOverride = const Value.absent(),
    bool? isReimbursable,
    bool? isOccasional,
    Value<Day?> expiresOn = const Value.absent(),
    Value<String?> repaysTransactionId = const Value.absent(),
  }) => TransactionRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    accountId: accountId ?? this.accountId,
    date: date ?? this.date,
    occurredAt: occurredAt.present ? occurredAt.value : this.occurredAt,
    bookedOn: bookedOn.present ? bookedOn.value : this.bookedOn,
    amountMinor: amountMinor ?? this.amountMinor,
    currency: currency ?? this.currency,
    originalAmountMinor: originalAmountMinor.present
        ? originalAmountMinor.value
        : this.originalAmountMinor,
    originalCurrency: originalCurrency.present
        ? originalCurrency.value
        : this.originalCurrency,
    fxRate: fxRate.present ? fxRate.value : this.fxRate,
    fxSource: fxSource.present ? fxSource.value : this.fxSource,
    fxStatus: fxStatus ?? this.fxStatus,
    fxRateDate: fxRateDate.present ? fxRateDate.value : this.fxRateDate,
    referenceRateId: referenceRateId.present
        ? referenceRateId.value
        : this.referenceRateId,
    feeOfId: feeOfId.present ? feeOfId.value : this.feeOfId,
    restOfId: restOfId.present ? restOfId.value : this.restOfId,
    payeeId: payeeId.present ? payeeId.value : this.payeeId,
    descriptionRaw: descriptionRaw.present
        ? descriptionRaw.value
        : this.descriptionRaw,
    note: note.present ? note.value : this.note,
    searchText: searchText.present ? searchText.value : this.searchText,
    status: status ?? this.status,
    source: source ?? this.source,
    isHistory: isHistory ?? this.isHistory,
    importBatchId: importBatchId.present
        ? importBatchId.value
        : this.importBatchId,
    importHash: importHash.present ? importHash.value : this.importHash,
    externalRef: externalRef.present ? externalRef.value : this.externalRef,
    balanceAfterMinor: balanceAfterMinor.present
        ? balanceAfterMinor.value
        : this.balanceAfterMinor,
    transferPeerId: transferPeerId.present
        ? transferPeerId.value
        : this.transferPeerId,
    jurisdictionOverride: jurisdictionOverride.present
        ? jurisdictionOverride.value
        : this.jurisdictionOverride,
    isReimbursable: isReimbursable ?? this.isReimbursable,
    isOccasional: isOccasional ?? this.isOccasional,
    expiresOn: expiresOn.present ? expiresOn.value : this.expiresOn,
    repaysTransactionId: repaysTransactionId.present
        ? repaysTransactionId.value
        : this.repaysTransactionId,
  );
  TransactionRow copyWithCompanion(TransactionTableCompanion data) {
    return TransactionRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      date: data.date.present ? data.date.value : this.date,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      bookedOn: data.bookedOn.present ? data.bookedOn.value : this.bookedOn,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      currency: data.currency.present ? data.currency.value : this.currency,
      originalAmountMinor: data.originalAmountMinor.present
          ? data.originalAmountMinor.value
          : this.originalAmountMinor,
      originalCurrency: data.originalCurrency.present
          ? data.originalCurrency.value
          : this.originalCurrency,
      fxRate: data.fxRate.present ? data.fxRate.value : this.fxRate,
      fxSource: data.fxSource.present ? data.fxSource.value : this.fxSource,
      fxStatus: data.fxStatus.present ? data.fxStatus.value : this.fxStatus,
      fxRateDate: data.fxRateDate.present
          ? data.fxRateDate.value
          : this.fxRateDate,
      referenceRateId: data.referenceRateId.present
          ? data.referenceRateId.value
          : this.referenceRateId,
      feeOfId: data.feeOfId.present ? data.feeOfId.value : this.feeOfId,
      restOfId: data.restOfId.present ? data.restOfId.value : this.restOfId,
      payeeId: data.payeeId.present ? data.payeeId.value : this.payeeId,
      descriptionRaw: data.descriptionRaw.present
          ? data.descriptionRaw.value
          : this.descriptionRaw,
      note: data.note.present ? data.note.value : this.note,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      status: data.status.present ? data.status.value : this.status,
      source: data.source.present ? data.source.value : this.source,
      isHistory: data.isHistory.present ? data.isHistory.value : this.isHistory,
      importBatchId: data.importBatchId.present
          ? data.importBatchId.value
          : this.importBatchId,
      importHash: data.importHash.present
          ? data.importHash.value
          : this.importHash,
      externalRef: data.externalRef.present
          ? data.externalRef.value
          : this.externalRef,
      balanceAfterMinor: data.balanceAfterMinor.present
          ? data.balanceAfterMinor.value
          : this.balanceAfterMinor,
      transferPeerId: data.transferPeerId.present
          ? data.transferPeerId.value
          : this.transferPeerId,
      jurisdictionOverride: data.jurisdictionOverride.present
          ? data.jurisdictionOverride.value
          : this.jurisdictionOverride,
      isReimbursable: data.isReimbursable.present
          ? data.isReimbursable.value
          : this.isReimbursable,
      isOccasional: data.isOccasional.present
          ? data.isOccasional.value
          : this.isOccasional,
      expiresOn: data.expiresOn.present ? data.expiresOn.value : this.expiresOn,
      repaysTransactionId: data.repaysTransactionId.present
          ? data.repaysTransactionId.value
          : this.repaysTransactionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('bookedOn: $bookedOn, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('originalAmountMinor: $originalAmountMinor, ')
          ..write('originalCurrency: $originalCurrency, ')
          ..write('fxRate: $fxRate, ')
          ..write('fxSource: $fxSource, ')
          ..write('fxStatus: $fxStatus, ')
          ..write('fxRateDate: $fxRateDate, ')
          ..write('referenceRateId: $referenceRateId, ')
          ..write('feeOfId: $feeOfId, ')
          ..write('restOfId: $restOfId, ')
          ..write('payeeId: $payeeId, ')
          ..write('descriptionRaw: $descriptionRaw, ')
          ..write('note: $note, ')
          ..write('searchText: $searchText, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('isHistory: $isHistory, ')
          ..write('importBatchId: $importBatchId, ')
          ..write('importHash: $importHash, ')
          ..write('externalRef: $externalRef, ')
          ..write('balanceAfterMinor: $balanceAfterMinor, ')
          ..write('transferPeerId: $transferPeerId, ')
          ..write('jurisdictionOverride: $jurisdictionOverride, ')
          ..write('isReimbursable: $isReimbursable, ')
          ..write('isOccasional: $isOccasional, ')
          ..write('expiresOn: $expiresOn, ')
          ..write('repaysTransactionId: $repaysTransactionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    accountId,
    date,
    occurredAt,
    bookedOn,
    amountMinor,
    currency,
    originalAmountMinor,
    originalCurrency,
    fxRate,
    fxSource,
    fxStatus,
    fxRateDate,
    referenceRateId,
    feeOfId,
    restOfId,
    payeeId,
    descriptionRaw,
    note,
    searchText,
    status,
    source,
    isHistory,
    importBatchId,
    importHash,
    externalRef,
    balanceAfterMinor,
    transferPeerId,
    jurisdictionOverride,
    isReimbursable,
    isOccasional,
    expiresOn,
    repaysTransactionId,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.accountId == this.accountId &&
          other.date == this.date &&
          other.occurredAt == this.occurredAt &&
          other.bookedOn == this.bookedOn &&
          other.amountMinor == this.amountMinor &&
          other.currency == this.currency &&
          other.originalAmountMinor == this.originalAmountMinor &&
          other.originalCurrency == this.originalCurrency &&
          other.fxRate == this.fxRate &&
          other.fxSource == this.fxSource &&
          other.fxStatus == this.fxStatus &&
          other.fxRateDate == this.fxRateDate &&
          other.referenceRateId == this.referenceRateId &&
          other.feeOfId == this.feeOfId &&
          other.restOfId == this.restOfId &&
          other.payeeId == this.payeeId &&
          other.descriptionRaw == this.descriptionRaw &&
          other.note == this.note &&
          other.searchText == this.searchText &&
          other.status == this.status &&
          other.source == this.source &&
          other.isHistory == this.isHistory &&
          other.importBatchId == this.importBatchId &&
          other.importHash == this.importHash &&
          other.externalRef == this.externalRef &&
          other.balanceAfterMinor == this.balanceAfterMinor &&
          other.transferPeerId == this.transferPeerId &&
          other.jurisdictionOverride == this.jurisdictionOverride &&
          other.isReimbursable == this.isReimbursable &&
          other.isOccasional == this.isOccasional &&
          other.expiresOn == this.expiresOn &&
          other.repaysTransactionId == this.repaysTransactionId);
}

class TransactionTableCompanion extends UpdateCompanion<TransactionRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> accountId;
  final Value<Day> date;
  final Value<DateTime?> occurredAt;
  final Value<Day?> bookedOn;
  final Value<int> amountMinor;
  final Value<String> currency;
  final Value<int?> originalAmountMinor;
  final Value<String?> originalCurrency;
  final Value<String?> fxRate;
  final Value<FxSource?> fxSource;
  final Value<FxStatus> fxStatus;
  final Value<Day?> fxRateDate;
  final Value<String?> referenceRateId;
  final Value<String?> feeOfId;
  final Value<String?> restOfId;
  final Value<String?> payeeId;
  final Value<String?> descriptionRaw;
  final Value<String?> note;
  final Value<String?> searchText;
  final Value<EntryStatus> status;
  final Value<EntrySource> source;
  final Value<bool> isHistory;
  final Value<String?> importBatchId;
  final Value<String?> importHash;
  final Value<String?> externalRef;
  final Value<int?> balanceAfterMinor;
  final Value<String?> transferPeerId;
  final Value<String?> jurisdictionOverride;
  final Value<bool> isReimbursable;
  final Value<bool> isOccasional;
  final Value<Day?> expiresOn;
  final Value<String?> repaysTransactionId;
  final Value<int> rowid;
  const TransactionTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.accountId = const Value.absent(),
    this.date = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.bookedOn = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.currency = const Value.absent(),
    this.originalAmountMinor = const Value.absent(),
    this.originalCurrency = const Value.absent(),
    this.fxRate = const Value.absent(),
    this.fxSource = const Value.absent(),
    this.fxStatus = const Value.absent(),
    this.fxRateDate = const Value.absent(),
    this.referenceRateId = const Value.absent(),
    this.feeOfId = const Value.absent(),
    this.restOfId = const Value.absent(),
    this.payeeId = const Value.absent(),
    this.descriptionRaw = const Value.absent(),
    this.note = const Value.absent(),
    this.searchText = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.isHistory = const Value.absent(),
    this.importBatchId = const Value.absent(),
    this.importHash = const Value.absent(),
    this.externalRef = const Value.absent(),
    this.balanceAfterMinor = const Value.absent(),
    this.transferPeerId = const Value.absent(),
    this.jurisdictionOverride = const Value.absent(),
    this.isReimbursable = const Value.absent(),
    this.isOccasional = const Value.absent(),
    this.expiresOn = const Value.absent(),
    this.repaysTransactionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String accountId,
    required Day date,
    this.occurredAt = const Value.absent(),
    this.bookedOn = const Value.absent(),
    required int amountMinor,
    required String currency,
    this.originalAmountMinor = const Value.absent(),
    this.originalCurrency = const Value.absent(),
    this.fxRate = const Value.absent(),
    this.fxSource = const Value.absent(),
    required FxStatus fxStatus,
    this.fxRateDate = const Value.absent(),
    this.referenceRateId = const Value.absent(),
    this.feeOfId = const Value.absent(),
    this.restOfId = const Value.absent(),
    this.payeeId = const Value.absent(),
    this.descriptionRaw = const Value.absent(),
    this.note = const Value.absent(),
    this.searchText = const Value.absent(),
    required EntryStatus status,
    required EntrySource source,
    required bool isHistory,
    this.importBatchId = const Value.absent(),
    this.importHash = const Value.absent(),
    this.externalRef = const Value.absent(),
    this.balanceAfterMinor = const Value.absent(),
    this.transferPeerId = const Value.absent(),
    this.jurisdictionOverride = const Value.absent(),
    required bool isReimbursable,
    this.isOccasional = const Value.absent(),
    this.expiresOn = const Value.absent(),
    this.repaysTransactionId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       accountId = Value(accountId),
       date = Value(date),
       amountMinor = Value(amountMinor),
       currency = Value(currency),
       fxStatus = Value(fxStatus),
       status = Value(status),
       source = Value(source),
       isHistory = Value(isHistory),
       isReimbursable = Value(isReimbursable);
  static Insertable<TransactionRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? accountId,
    Expression<String>? date,
    Expression<int>? occurredAt,
    Expression<String>? bookedOn,
    Expression<int>? amountMinor,
    Expression<String>? currency,
    Expression<int>? originalAmountMinor,
    Expression<String>? originalCurrency,
    Expression<String>? fxRate,
    Expression<String>? fxSource,
    Expression<String>? fxStatus,
    Expression<String>? fxRateDate,
    Expression<String>? referenceRateId,
    Expression<String>? feeOfId,
    Expression<String>? restOfId,
    Expression<String>? payeeId,
    Expression<String>? descriptionRaw,
    Expression<String>? note,
    Expression<String>? searchText,
    Expression<String>? status,
    Expression<String>? source,
    Expression<bool>? isHistory,
    Expression<String>? importBatchId,
    Expression<String>? importHash,
    Expression<String>? externalRef,
    Expression<int>? balanceAfterMinor,
    Expression<String>? transferPeerId,
    Expression<String>? jurisdictionOverride,
    Expression<bool>? isReimbursable,
    Expression<bool>? isOccasional,
    Expression<String>? expiresOn,
    Expression<String>? repaysTransactionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (accountId != null) 'account_id': accountId,
      if (date != null) 'date': date,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (bookedOn != null) 'booked_on': bookedOn,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (currency != null) 'currency': currency,
      if (originalAmountMinor != null)
        'original_amount_minor': originalAmountMinor,
      if (originalCurrency != null) 'original_currency': originalCurrency,
      if (fxRate != null) 'fx_rate': fxRate,
      if (fxSource != null) 'fx_source': fxSource,
      if (fxStatus != null) 'fx_status': fxStatus,
      if (fxRateDate != null) 'fx_rate_date': fxRateDate,
      if (referenceRateId != null) 'reference_rate_id': referenceRateId,
      if (feeOfId != null) 'fee_of_id': feeOfId,
      if (restOfId != null) 'rest_of_id': restOfId,
      if (payeeId != null) 'payee_id': payeeId,
      if (descriptionRaw != null) 'description_raw': descriptionRaw,
      if (note != null) 'note': note,
      if (searchText != null) 'search_text': searchText,
      if (status != null) 'status': status,
      if (source != null) 'source': source,
      if (isHistory != null) 'is_history': isHistory,
      if (importBatchId != null) 'import_batch_id': importBatchId,
      if (importHash != null) 'import_hash': importHash,
      if (externalRef != null) 'external_ref': externalRef,
      if (balanceAfterMinor != null) 'balance_after_minor': balanceAfterMinor,
      if (transferPeerId != null) 'transfer_peer_id': transferPeerId,
      if (jurisdictionOverride != null)
        'jurisdiction_override': jurisdictionOverride,
      if (isReimbursable != null) 'is_reimbursable': isReimbursable,
      if (isOccasional != null) 'is_occasional': isOccasional,
      if (expiresOn != null) 'expires_on': expiresOn,
      if (repaysTransactionId != null)
        'repays_transaction_id': repaysTransactionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? accountId,
    Value<Day>? date,
    Value<DateTime?>? occurredAt,
    Value<Day?>? bookedOn,
    Value<int>? amountMinor,
    Value<String>? currency,
    Value<int?>? originalAmountMinor,
    Value<String?>? originalCurrency,
    Value<String?>? fxRate,
    Value<FxSource?>? fxSource,
    Value<FxStatus>? fxStatus,
    Value<Day?>? fxRateDate,
    Value<String?>? referenceRateId,
    Value<String?>? feeOfId,
    Value<String?>? restOfId,
    Value<String?>? payeeId,
    Value<String?>? descriptionRaw,
    Value<String?>? note,
    Value<String?>? searchText,
    Value<EntryStatus>? status,
    Value<EntrySource>? source,
    Value<bool>? isHistory,
    Value<String?>? importBatchId,
    Value<String?>? importHash,
    Value<String?>? externalRef,
    Value<int?>? balanceAfterMinor,
    Value<String?>? transferPeerId,
    Value<String?>? jurisdictionOverride,
    Value<bool>? isReimbursable,
    Value<bool>? isOccasional,
    Value<Day?>? expiresOn,
    Value<String?>? repaysTransactionId,
    Value<int>? rowid,
  }) {
    return TransactionTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      accountId: accountId ?? this.accountId,
      date: date ?? this.date,
      occurredAt: occurredAt ?? this.occurredAt,
      bookedOn: bookedOn ?? this.bookedOn,
      amountMinor: amountMinor ?? this.amountMinor,
      currency: currency ?? this.currency,
      originalAmountMinor: originalAmountMinor ?? this.originalAmountMinor,
      originalCurrency: originalCurrency ?? this.originalCurrency,
      fxRate: fxRate ?? this.fxRate,
      fxSource: fxSource ?? this.fxSource,
      fxStatus: fxStatus ?? this.fxStatus,
      fxRateDate: fxRateDate ?? this.fxRateDate,
      referenceRateId: referenceRateId ?? this.referenceRateId,
      feeOfId: feeOfId ?? this.feeOfId,
      restOfId: restOfId ?? this.restOfId,
      payeeId: payeeId ?? this.payeeId,
      descriptionRaw: descriptionRaw ?? this.descriptionRaw,
      note: note ?? this.note,
      searchText: searchText ?? this.searchText,
      status: status ?? this.status,
      source: source ?? this.source,
      isHistory: isHistory ?? this.isHistory,
      importBatchId: importBatchId ?? this.importBatchId,
      importHash: importHash ?? this.importHash,
      externalRef: externalRef ?? this.externalRef,
      balanceAfterMinor: balanceAfterMinor ?? this.balanceAfterMinor,
      transferPeerId: transferPeerId ?? this.transferPeerId,
      jurisdictionOverride: jurisdictionOverride ?? this.jurisdictionOverride,
      isReimbursable: isReimbursable ?? this.isReimbursable,
      isOccasional: isOccasional ?? this.isOccasional,
      expiresOn: expiresOn ?? this.expiresOn,
      repaysTransactionId: repaysTransactionId ?? this.repaysTransactionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $TransactionTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $TransactionTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $TransactionTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(
        $TransactionTableTable.$converterdate.toSql(date.value),
      );
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(
        $TransactionTableTable.$converteroccurredAtn.toSql(occurredAt.value),
      );
    }
    if (bookedOn.present) {
      map['booked_on'] = Variable<String>(
        $TransactionTableTable.$converterbookedOnn.toSql(bookedOn.value),
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (originalAmountMinor.present) {
      map['original_amount_minor'] = Variable<int>(originalAmountMinor.value);
    }
    if (originalCurrency.present) {
      map['original_currency'] = Variable<String>(originalCurrency.value);
    }
    if (fxRate.present) {
      map['fx_rate'] = Variable<String>(fxRate.value);
    }
    if (fxSource.present) {
      map['fx_source'] = Variable<String>(
        $TransactionTableTable.$converterfxSourcen.toSql(fxSource.value),
      );
    }
    if (fxStatus.present) {
      map['fx_status'] = Variable<String>(
        $TransactionTableTable.$converterfxStatus.toSql(fxStatus.value),
      );
    }
    if (fxRateDate.present) {
      map['fx_rate_date'] = Variable<String>(
        $TransactionTableTable.$converterfxRateDaten.toSql(fxRateDate.value),
      );
    }
    if (referenceRateId.present) {
      map['reference_rate_id'] = Variable<String>(referenceRateId.value);
    }
    if (feeOfId.present) {
      map['fee_of_id'] = Variable<String>(feeOfId.value);
    }
    if (restOfId.present) {
      map['rest_of_id'] = Variable<String>(restOfId.value);
    }
    if (payeeId.present) {
      map['payee_id'] = Variable<String>(payeeId.value);
    }
    if (descriptionRaw.present) {
      map['description_raw'] = Variable<String>(descriptionRaw.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $TransactionTableTable.$converterstatus.toSql(status.value),
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(
        $TransactionTableTable.$convertersource.toSql(source.value),
      );
    }
    if (isHistory.present) {
      map['is_history'] = Variable<bool>(isHistory.value);
    }
    if (importBatchId.present) {
      map['import_batch_id'] = Variable<String>(importBatchId.value);
    }
    if (importHash.present) {
      map['import_hash'] = Variable<String>(importHash.value);
    }
    if (externalRef.present) {
      map['external_ref'] = Variable<String>(externalRef.value);
    }
    if (balanceAfterMinor.present) {
      map['balance_after_minor'] = Variable<int>(balanceAfterMinor.value);
    }
    if (transferPeerId.present) {
      map['transfer_peer_id'] = Variable<String>(transferPeerId.value);
    }
    if (jurisdictionOverride.present) {
      map['jurisdiction_override'] = Variable<String>(
        jurisdictionOverride.value,
      );
    }
    if (isReimbursable.present) {
      map['is_reimbursable'] = Variable<bool>(isReimbursable.value);
    }
    if (isOccasional.present) {
      map['is_occasional'] = Variable<bool>(isOccasional.value);
    }
    if (expiresOn.present) {
      map['expires_on'] = Variable<String>(
        $TransactionTableTable.$converterexpiresOnn.toSql(expiresOn.value),
      );
    }
    if (repaysTransactionId.present) {
      map['repays_transaction_id'] = Variable<String>(
        repaysTransactionId.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('accountId: $accountId, ')
          ..write('date: $date, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('bookedOn: $bookedOn, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('currency: $currency, ')
          ..write('originalAmountMinor: $originalAmountMinor, ')
          ..write('originalCurrency: $originalCurrency, ')
          ..write('fxRate: $fxRate, ')
          ..write('fxSource: $fxSource, ')
          ..write('fxStatus: $fxStatus, ')
          ..write('fxRateDate: $fxRateDate, ')
          ..write('referenceRateId: $referenceRateId, ')
          ..write('feeOfId: $feeOfId, ')
          ..write('restOfId: $restOfId, ')
          ..write('payeeId: $payeeId, ')
          ..write('descriptionRaw: $descriptionRaw, ')
          ..write('note: $note, ')
          ..write('searchText: $searchText, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('isHistory: $isHistory, ')
          ..write('importBatchId: $importBatchId, ')
          ..write('importHash: $importHash, ')
          ..write('externalRef: $externalRef, ')
          ..write('balanceAfterMinor: $balanceAfterMinor, ')
          ..write('transferPeerId: $transferPeerId, ')
          ..write('jurisdictionOverride: $jurisdictionOverride, ')
          ..write('isReimbursable: $isReimbursable, ')
          ..write('isOccasional: $isOccasional, ')
          ..write('expiresOn: $expiresOn, ')
          ..write('repaysTransactionId: $repaysTransactionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionSplitTableTable extends TransactionSplitTable
    with TableInfo<$TransactionSplitTableTable, TransactionSplitRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionSplitTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $TransactionSplitTableTable.$convertercreatedAt,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $TransactionSplitTableTable.$converterupdatedAt,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $TransactionSplitTableTable.$converterdeletedAtn,
      );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES category (id)',
    ),
  );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originalAmountMinorMeta =
      const VerificationMeta('originalAmountMinor');
  @override
  late final GeneratedColumn<int> originalAmountMinor = GeneratedColumn<int>(
    'original_amount_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _memoMeta = const VerificationMeta('memo');
  @override
  late final GeneratedColumn<String> memo = GeneratedColumn<String>(
    'memo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CategorySource, String>
  categorySource =
      GeneratedColumn<String>(
        'category_source',
        aliasedName,
        false,
        check: () => categorySource.isIn(const [
          'user',
          'rule',
          'payee_default',
          'learned',
          'words',
          'starter',
          'imported',
          'none',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CategorySource>(
        $TransactionSplitTableTable.$convertercategorySource,
      );
  static const VerificationMeta _confidenceBpMeta = const VerificationMeta(
    'confidenceBp',
  );
  @override
  late final GeneratedColumn<int> confidenceBp = GeneratedColumn<int>(
    'confidence_bp',
    aliasedName,
    true,
    check: () => ComparableExpr(confidenceBp).isBetweenValues(0, 10000),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> confirmedAt =
      GeneratedColumn<int>(
        'confirmed_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $TransactionSplitTableTable.$converterconfirmedAtn,
      );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proposedCategoryIdMeta =
      const VerificationMeta('proposedCategoryId');
  @override
  late final GeneratedColumn<String> proposedCategoryId =
      GeneratedColumn<String>(
        'proposed_category_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES category (id)',
        ),
      );
  static const VerificationMeta _evidenceMeta = const VerificationMeta(
    'evidence',
  );
  @override
  late final GeneratedColumn<String> evidence = GeneratedColumn<String>(
    'evidence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    transactionId,
    categoryId,
    amountMinor,
    originalAmountMinor,
    memo,
    categorySource,
    confidenceBp,
    confirmedAt,
    sortOrder,
    proposedCategoryId,
    evidence,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_split';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionSplitRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('original_amount_minor')) {
      context.handle(
        _originalAmountMinorMeta,
        originalAmountMinor.isAcceptableOrUnknown(
          data['original_amount_minor']!,
          _originalAmountMinorMeta,
        ),
      );
    }
    if (data.containsKey('memo')) {
      context.handle(
        _memoMeta,
        memo.isAcceptableOrUnknown(data['memo']!, _memoMeta),
      );
    }
    if (data.containsKey('confidence_bp')) {
      context.handle(
        _confidenceBpMeta,
        confidenceBp.isAcceptableOrUnknown(
          data['confidence_bp']!,
          _confidenceBpMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('proposed_category_id')) {
      context.handle(
        _proposedCategoryIdMeta,
        proposedCategoryId.isAcceptableOrUnknown(
          data['proposed_category_id']!,
          _proposedCategoryIdMeta,
        ),
      );
    }
    if (data.containsKey('evidence')) {
      context.handle(
        _evidenceMeta,
        evidence.isAcceptableOrUnknown(data['evidence']!, _evidenceMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransactionSplitRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionSplitRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $TransactionSplitTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $TransactionSplitTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $TransactionSplitTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      originalAmountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}original_amount_minor'],
      ),
      memo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}memo'],
      ),
      categorySource: $TransactionSplitTableTable.$convertercategorySource
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.string,
              data['${effectivePrefix}category_source'],
            )!,
          ),
      confidenceBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confidence_bp'],
      ),
      confirmedAt: $TransactionSplitTableTable.$converterconfirmedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}confirmed_at'],
        ),
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      proposedCategoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}proposed_category_id'],
      ),
      evidence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence'],
      ),
    );
  }

  @override
  $TransactionSplitTableTable createAlias(String alias) {
    return $TransactionSplitTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<CategorySource, String> $convertercategorySource =
      const EnumConverter(CategorySource.values);
  static TypeConverter<DateTime, int> $converterconfirmedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterconfirmedAtn =
      NullAwareTypeConverter.wrap($converterconfirmedAt);
  @override
  bool get isStrict => true;
}

class TransactionSplitRow extends DataClass
    implements Insertable<TransactionSplitRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String transactionId;
  final String? categoryId;
  final int amountMinor;
  final int? originalAmountMinor;
  final String? memo;
  final CategorySource categorySource;
  final int? confidenceBp;
  final DateTime? confirmedAt;
  final int sortOrder;
  final String? proposedCategoryId;
  final String? evidence;
  const TransactionSplitRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.transactionId,
    this.categoryId,
    required this.amountMinor,
    this.originalAmountMinor,
    this.memo,
    required this.categorySource,
    this.confidenceBp,
    this.confirmedAt,
    required this.sortOrder,
    this.proposedCategoryId,
    this.evidence,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $TransactionSplitTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $TransactionSplitTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $TransactionSplitTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['transaction_id'] = Variable<String>(transactionId);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    if (!nullToAbsent || originalAmountMinor != null) {
      map['original_amount_minor'] = Variable<int>(originalAmountMinor);
    }
    if (!nullToAbsent || memo != null) {
      map['memo'] = Variable<String>(memo);
    }
    {
      map['category_source'] = Variable<String>(
        $TransactionSplitTableTable.$convertercategorySource.toSql(
          categorySource,
        ),
      );
    }
    if (!nullToAbsent || confidenceBp != null) {
      map['confidence_bp'] = Variable<int>(confidenceBp);
    }
    if (!nullToAbsent || confirmedAt != null) {
      map['confirmed_at'] = Variable<int>(
        $TransactionSplitTableTable.$converterconfirmedAtn.toSql(confirmedAt),
      );
    }
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || proposedCategoryId != null) {
      map['proposed_category_id'] = Variable<String>(proposedCategoryId);
    }
    if (!nullToAbsent || evidence != null) {
      map['evidence'] = Variable<String>(evidence);
    }
    return map;
  }

  TransactionSplitTableCompanion toCompanion(bool nullToAbsent) {
    return TransactionSplitTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      transactionId: Value(transactionId),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      amountMinor: Value(amountMinor),
      originalAmountMinor: originalAmountMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(originalAmountMinor),
      memo: memo == null && nullToAbsent ? const Value.absent() : Value(memo),
      categorySource: Value(categorySource),
      confidenceBp: confidenceBp == null && nullToAbsent
          ? const Value.absent()
          : Value(confidenceBp),
      confirmedAt: confirmedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(confirmedAt),
      sortOrder: Value(sortOrder),
      proposedCategoryId: proposedCategoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(proposedCategoryId),
      evidence: evidence == null && nullToAbsent
          ? const Value.absent()
          : Value(evidence),
    );
  }

  factory TransactionSplitRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionSplitRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      originalAmountMinor: serializer.fromJson<int?>(
        json['originalAmountMinor'],
      ),
      memo: serializer.fromJson<String?>(json['memo']),
      categorySource: serializer.fromJson<CategorySource>(
        json['categorySource'],
      ),
      confidenceBp: serializer.fromJson<int?>(json['confidenceBp']),
      confirmedAt: serializer.fromJson<DateTime?>(json['confirmedAt']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      proposedCategoryId: serializer.fromJson<String?>(
        json['proposedCategoryId'],
      ),
      evidence: serializer.fromJson<String?>(json['evidence']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'transactionId': serializer.toJson<String>(transactionId),
      'categoryId': serializer.toJson<String?>(categoryId),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'originalAmountMinor': serializer.toJson<int?>(originalAmountMinor),
      'memo': serializer.toJson<String?>(memo),
      'categorySource': serializer.toJson<CategorySource>(categorySource),
      'confidenceBp': serializer.toJson<int?>(confidenceBp),
      'confirmedAt': serializer.toJson<DateTime?>(confirmedAt),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'proposedCategoryId': serializer.toJson<String?>(proposedCategoryId),
      'evidence': serializer.toJson<String?>(evidence),
    };
  }

  TransactionSplitRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? transactionId,
    Value<String?> categoryId = const Value.absent(),
    int? amountMinor,
    Value<int?> originalAmountMinor = const Value.absent(),
    Value<String?> memo = const Value.absent(),
    CategorySource? categorySource,
    Value<int?> confidenceBp = const Value.absent(),
    Value<DateTime?> confirmedAt = const Value.absent(),
    int? sortOrder,
    Value<String?> proposedCategoryId = const Value.absent(),
    Value<String?> evidence = const Value.absent(),
  }) => TransactionSplitRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    transactionId: transactionId ?? this.transactionId,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    amountMinor: amountMinor ?? this.amountMinor,
    originalAmountMinor: originalAmountMinor.present
        ? originalAmountMinor.value
        : this.originalAmountMinor,
    memo: memo.present ? memo.value : this.memo,
    categorySource: categorySource ?? this.categorySource,
    confidenceBp: confidenceBp.present ? confidenceBp.value : this.confidenceBp,
    confirmedAt: confirmedAt.present ? confirmedAt.value : this.confirmedAt,
    sortOrder: sortOrder ?? this.sortOrder,
    proposedCategoryId: proposedCategoryId.present
        ? proposedCategoryId.value
        : this.proposedCategoryId,
    evidence: evidence.present ? evidence.value : this.evidence,
  );
  TransactionSplitRow copyWithCompanion(TransactionSplitTableCompanion data) {
    return TransactionSplitRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      originalAmountMinor: data.originalAmountMinor.present
          ? data.originalAmountMinor.value
          : this.originalAmountMinor,
      memo: data.memo.present ? data.memo.value : this.memo,
      categorySource: data.categorySource.present
          ? data.categorySource.value
          : this.categorySource,
      confidenceBp: data.confidenceBp.present
          ? data.confidenceBp.value
          : this.confidenceBp,
      confirmedAt: data.confirmedAt.present
          ? data.confirmedAt.value
          : this.confirmedAt,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      proposedCategoryId: data.proposedCategoryId.present
          ? data.proposedCategoryId.value
          : this.proposedCategoryId,
      evidence: data.evidence.present ? data.evidence.value : this.evidence,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSplitRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('originalAmountMinor: $originalAmountMinor, ')
          ..write('memo: $memo, ')
          ..write('categorySource: $categorySource, ')
          ..write('confidenceBp: $confidenceBp, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('proposedCategoryId: $proposedCategoryId, ')
          ..write('evidence: $evidence')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    transactionId,
    categoryId,
    amountMinor,
    originalAmountMinor,
    memo,
    categorySource,
    confidenceBp,
    confirmedAt,
    sortOrder,
    proposedCategoryId,
    evidence,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionSplitRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.transactionId == this.transactionId &&
          other.categoryId == this.categoryId &&
          other.amountMinor == this.amountMinor &&
          other.originalAmountMinor == this.originalAmountMinor &&
          other.memo == this.memo &&
          other.categorySource == this.categorySource &&
          other.confidenceBp == this.confidenceBp &&
          other.confirmedAt == this.confirmedAt &&
          other.sortOrder == this.sortOrder &&
          other.proposedCategoryId == this.proposedCategoryId &&
          other.evidence == this.evidence);
}

class TransactionSplitTableCompanion
    extends UpdateCompanion<TransactionSplitRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> transactionId;
  final Value<String?> categoryId;
  final Value<int> amountMinor;
  final Value<int?> originalAmountMinor;
  final Value<String?> memo;
  final Value<CategorySource> categorySource;
  final Value<int?> confidenceBp;
  final Value<DateTime?> confirmedAt;
  final Value<int> sortOrder;
  final Value<String?> proposedCategoryId;
  final Value<String?> evidence;
  final Value<int> rowid;
  const TransactionSplitTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.originalAmountMinor = const Value.absent(),
    this.memo = const Value.absent(),
    this.categorySource = const Value.absent(),
    this.confidenceBp = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.proposedCategoryId = const Value.absent(),
    this.evidence = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionSplitTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String transactionId,
    this.categoryId = const Value.absent(),
    required int amountMinor,
    this.originalAmountMinor = const Value.absent(),
    this.memo = const Value.absent(),
    required CategorySource categorySource,
    this.confidenceBp = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    required int sortOrder,
    this.proposedCategoryId = const Value.absent(),
    this.evidence = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       transactionId = Value(transactionId),
       amountMinor = Value(amountMinor),
       categorySource = Value(categorySource),
       sortOrder = Value(sortOrder);
  static Insertable<TransactionSplitRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? transactionId,
    Expression<String>? categoryId,
    Expression<int>? amountMinor,
    Expression<int>? originalAmountMinor,
    Expression<String>? memo,
    Expression<String>? categorySource,
    Expression<int>? confidenceBp,
    Expression<int>? confirmedAt,
    Expression<int>? sortOrder,
    Expression<String>? proposedCategoryId,
    Expression<String>? evidence,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (transactionId != null) 'transaction_id': transactionId,
      if (categoryId != null) 'category_id': categoryId,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (originalAmountMinor != null)
        'original_amount_minor': originalAmountMinor,
      if (memo != null) 'memo': memo,
      if (categorySource != null) 'category_source': categorySource,
      if (confidenceBp != null) 'confidence_bp': confidenceBp,
      if (confirmedAt != null) 'confirmed_at': confirmedAt,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (proposedCategoryId != null)
        'proposed_category_id': proposedCategoryId,
      if (evidence != null) 'evidence': evidence,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionSplitTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? transactionId,
    Value<String?>? categoryId,
    Value<int>? amountMinor,
    Value<int?>? originalAmountMinor,
    Value<String?>? memo,
    Value<CategorySource>? categorySource,
    Value<int?>? confidenceBp,
    Value<DateTime?>? confirmedAt,
    Value<int>? sortOrder,
    Value<String?>? proposedCategoryId,
    Value<String?>? evidence,
    Value<int>? rowid,
  }) {
    return TransactionSplitTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      transactionId: transactionId ?? this.transactionId,
      categoryId: categoryId ?? this.categoryId,
      amountMinor: amountMinor ?? this.amountMinor,
      originalAmountMinor: originalAmountMinor ?? this.originalAmountMinor,
      memo: memo ?? this.memo,
      categorySource: categorySource ?? this.categorySource,
      confidenceBp: confidenceBp ?? this.confidenceBp,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      sortOrder: sortOrder ?? this.sortOrder,
      proposedCategoryId: proposedCategoryId ?? this.proposedCategoryId,
      evidence: evidence ?? this.evidence,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $TransactionSplitTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $TransactionSplitTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $TransactionSplitTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (originalAmountMinor.present) {
      map['original_amount_minor'] = Variable<int>(originalAmountMinor.value);
    }
    if (memo.present) {
      map['memo'] = Variable<String>(memo.value);
    }
    if (categorySource.present) {
      map['category_source'] = Variable<String>(
        $TransactionSplitTableTable.$convertercategorySource.toSql(
          categorySource.value,
        ),
      );
    }
    if (confidenceBp.present) {
      map['confidence_bp'] = Variable<int>(confidenceBp.value);
    }
    if (confirmedAt.present) {
      map['confirmed_at'] = Variable<int>(
        $TransactionSplitTableTable.$converterconfirmedAtn.toSql(
          confirmedAt.value,
        ),
      );
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (proposedCategoryId.present) {
      map['proposed_category_id'] = Variable<String>(proposedCategoryId.value);
    }
    if (evidence.present) {
      map['evidence'] = Variable<String>(evidence.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionSplitTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('originalAmountMinor: $originalAmountMinor, ')
          ..write('memo: $memo, ')
          ..write('categorySource: $categorySource, ')
          ..write('confidenceBp: $confidenceBp, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('proposedCategoryId: $proposedCategoryId, ')
          ..write('evidence: $evidence, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TagTableTable extends TagTable with TableInfo<$TagTableTable, TagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TagTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TagTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TagTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($TagTableTable.$converterdeletedAtn);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tag';
  @override
  VerificationContext validateIntegrity(
    Insertable<TagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TagRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $TagTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $TagTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $TagTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $TagTableTable createAlias(String alias) {
    return $TagTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class TagRow extends DataClass implements Insertable<TagRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String name;
  const TagRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $TagTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $TagTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $TagTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['name'] = Variable<String>(name);
    return map;
  }

  TagTableCompanion toCompanion(bool nullToAbsent) {
    return TagTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
    );
  }

  factory TagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TagRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'name': serializer.toJson<String>(name),
    };
  }

  TagRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? name,
  }) => TagRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
  );
  TagRow copyWithCompanion(TagTableCompanion data) {
    return TagRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TagRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(householdId, id, createdAt, updatedAt, deletedAt, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TagRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name);
}

class TagTableCompanion extends UpdateCompanion<TagRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> name;
  final Value<int> rowid;
  const TagTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TagTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String name,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       name = Value(name);
  static Insertable<TagRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TagTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return TagTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $TagTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $TagTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $TagTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TagTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransactionTagTableTable extends TransactionTagTable
    with TableInfo<$TransactionTagTableTable, TransactionTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransactionTagTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TransactionTagTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($TransactionTagTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $TransactionTagTableTable.$converterdeletedAtn,
      );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _tagIdMeta = const VerificationMeta('tagId');
  @override
  late final GeneratedColumn<String> tagId = GeneratedColumn<String>(
    'tag_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES tag (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    transactionId,
    tagId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transaction_tag';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransactionTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('tag_id')) {
      context.handle(
        _tagIdMeta,
        tagId.isAcceptableOrUnknown(data['tag_id']!, _tagIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tagIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {transactionId, tagId},
  ];
  @override
  TransactionTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransactionTagRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $TransactionTagTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $TransactionTagTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $TransactionTagTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      tagId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag_id'],
      )!,
    );
  }

  @override
  $TransactionTagTableTable createAlias(String alias) {
    return $TransactionTagTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class TransactionTagRow extends DataClass
    implements Insertable<TransactionTagRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String transactionId;
  final String tagId;
  const TransactionTagRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.transactionId,
    required this.tagId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $TransactionTagTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $TransactionTagTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $TransactionTagTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['transaction_id'] = Variable<String>(transactionId);
    map['tag_id'] = Variable<String>(tagId);
    return map;
  }

  TransactionTagTableCompanion toCompanion(bool nullToAbsent) {
    return TransactionTagTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      transactionId: Value(transactionId),
      tagId: Value(tagId),
    );
  }

  factory TransactionTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransactionTagRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      tagId: serializer.fromJson<String>(json['tagId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'transactionId': serializer.toJson<String>(transactionId),
      'tagId': serializer.toJson<String>(tagId),
    };
  }

  TransactionTagRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? transactionId,
    String? tagId,
  }) => TransactionTagRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    transactionId: transactionId ?? this.transactionId,
    tagId: tagId ?? this.tagId,
  );
  TransactionTagRow copyWithCompanion(TransactionTagTableCompanion data) {
    return TransactionTagRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      tagId: data.tagId.present ? data.tagId.value : this.tagId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransactionTagRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('tagId: $tagId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    transactionId,
    tagId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransactionTagRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.transactionId == this.transactionId &&
          other.tagId == this.tagId);
}

class TransactionTagTableCompanion extends UpdateCompanion<TransactionTagRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> transactionId;
  final Value<String> tagId;
  final Value<int> rowid;
  const TransactionTagTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.tagId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransactionTagTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String transactionId,
    required String tagId,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       transactionId = Value(transactionId),
       tagId = Value(tagId);
  static Insertable<TransactionTagRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? transactionId,
    Expression<String>? tagId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (transactionId != null) 'transaction_id': transactionId,
      if (tagId != null) 'tag_id': tagId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransactionTagTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? transactionId,
    Value<String>? tagId,
    Value<int>? rowid,
  }) {
    return TransactionTagTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      transactionId: transactionId ?? this.transactionId,
      tagId: tagId ?? this.tagId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $TransactionTagTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $TransactionTagTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $TransactionTagTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (tagId.present) {
      map['tag_id'] = Variable<String>(tagId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransactionTagTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('transactionId: $transactionId, ')
          ..write('tagId: $tagId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConversionTableTable extends ConversionTable
    with TableInfo<$ConversionTableTable, ConversionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversionTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ConversionTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ConversionTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ConversionTableTable.$converterdeletedAtn);
  static const VerificationMeta _legOutIdMeta = const VerificationMeta(
    'legOutId',
  );
  @override
  late final GeneratedColumn<String> legOutId = GeneratedColumn<String>(
    'leg_out_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _legInIdMeta = const VerificationMeta(
    'legInId',
  );
  @override
  late final GeneratedColumn<String> legInId = GeneratedColumn<String>(
    'leg_in_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _realisedRateMeta = const VerificationMeta(
    'realisedRate',
  );
  @override
  late final GeneratedColumn<String> realisedRate = GeneratedColumn<String>(
    'realised_rate',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _referenceRateIdMeta = const VerificationMeta(
    'referenceRateId',
  );
  @override
  late final GeneratedColumn<String> referenceRateId = GeneratedColumn<String>(
    'reference_rate_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _methodLabelMeta = const VerificationMeta(
    'methodLabel',
  );
  @override
  late final GeneratedColumn<String> methodLabel = GeneratedColumn<String>(
    'method_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    legOutId,
    legInId,
    realisedRate,
    referenceRateId,
    methodLabel,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversion';
  @override
  VerificationContext validateIntegrity(
    Insertable<ConversionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('leg_out_id')) {
      context.handle(
        _legOutIdMeta,
        legOutId.isAcceptableOrUnknown(data['leg_out_id']!, _legOutIdMeta),
      );
    } else if (isInserting) {
      context.missing(_legOutIdMeta);
    }
    if (data.containsKey('leg_in_id')) {
      context.handle(
        _legInIdMeta,
        legInId.isAcceptableOrUnknown(data['leg_in_id']!, _legInIdMeta),
      );
    } else if (isInserting) {
      context.missing(_legInIdMeta);
    }
    if (data.containsKey('realised_rate')) {
      context.handle(
        _realisedRateMeta,
        realisedRate.isAcceptableOrUnknown(
          data['realised_rate']!,
          _realisedRateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_realisedRateMeta);
    }
    if (data.containsKey('reference_rate_id')) {
      context.handle(
        _referenceRateIdMeta,
        referenceRateId.isAcceptableOrUnknown(
          data['reference_rate_id']!,
          _referenceRateIdMeta,
        ),
      );
    }
    if (data.containsKey('method_label')) {
      context.handle(
        _methodLabelMeta,
        methodLabel.isAcceptableOrUnknown(
          data['method_label']!,
          _methodLabelMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ConversionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ConversionRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $ConversionTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $ConversionTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $ConversionTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      legOutId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}leg_out_id'],
      )!,
      legInId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}leg_in_id'],
      )!,
      realisedRate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}realised_rate'],
      )!,
      referenceRateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reference_rate_id'],
      ),
      methodLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method_label'],
      ),
    );
  }

  @override
  $ConversionTableTable createAlias(String alias) {
    return $ConversionTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class ConversionRow extends DataClass implements Insertable<ConversionRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String legOutId;
  final String legInId;
  final String realisedRate;
  final String? referenceRateId;
  final String? methodLabel;
  const ConversionRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.legOutId,
    required this.legInId,
    required this.realisedRate,
    this.referenceRateId,
    this.methodLabel,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $ConversionTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $ConversionTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $ConversionTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['leg_out_id'] = Variable<String>(legOutId);
    map['leg_in_id'] = Variable<String>(legInId);
    map['realised_rate'] = Variable<String>(realisedRate);
    if (!nullToAbsent || referenceRateId != null) {
      map['reference_rate_id'] = Variable<String>(referenceRateId);
    }
    if (!nullToAbsent || methodLabel != null) {
      map['method_label'] = Variable<String>(methodLabel);
    }
    return map;
  }

  ConversionTableCompanion toCompanion(bool nullToAbsent) {
    return ConversionTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      legOutId: Value(legOutId),
      legInId: Value(legInId),
      realisedRate: Value(realisedRate),
      referenceRateId: referenceRateId == null && nullToAbsent
          ? const Value.absent()
          : Value(referenceRateId),
      methodLabel: methodLabel == null && nullToAbsent
          ? const Value.absent()
          : Value(methodLabel),
    );
  }

  factory ConversionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ConversionRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      legOutId: serializer.fromJson<String>(json['legOutId']),
      legInId: serializer.fromJson<String>(json['legInId']),
      realisedRate: serializer.fromJson<String>(json['realisedRate']),
      referenceRateId: serializer.fromJson<String?>(json['referenceRateId']),
      methodLabel: serializer.fromJson<String?>(json['methodLabel']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'legOutId': serializer.toJson<String>(legOutId),
      'legInId': serializer.toJson<String>(legInId),
      'realisedRate': serializer.toJson<String>(realisedRate),
      'referenceRateId': serializer.toJson<String?>(referenceRateId),
      'methodLabel': serializer.toJson<String?>(methodLabel),
    };
  }

  ConversionRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? legOutId,
    String? legInId,
    String? realisedRate,
    Value<String?> referenceRateId = const Value.absent(),
    Value<String?> methodLabel = const Value.absent(),
  }) => ConversionRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    legOutId: legOutId ?? this.legOutId,
    legInId: legInId ?? this.legInId,
    realisedRate: realisedRate ?? this.realisedRate,
    referenceRateId: referenceRateId.present
        ? referenceRateId.value
        : this.referenceRateId,
    methodLabel: methodLabel.present ? methodLabel.value : this.methodLabel,
  );
  ConversionRow copyWithCompanion(ConversionTableCompanion data) {
    return ConversionRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      legOutId: data.legOutId.present ? data.legOutId.value : this.legOutId,
      legInId: data.legInId.present ? data.legInId.value : this.legInId,
      realisedRate: data.realisedRate.present
          ? data.realisedRate.value
          : this.realisedRate,
      referenceRateId: data.referenceRateId.present
          ? data.referenceRateId.value
          : this.referenceRateId,
      methodLabel: data.methodLabel.present
          ? data.methodLabel.value
          : this.methodLabel,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ConversionRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('legOutId: $legOutId, ')
          ..write('legInId: $legInId, ')
          ..write('realisedRate: $realisedRate, ')
          ..write('referenceRateId: $referenceRateId, ')
          ..write('methodLabel: $methodLabel')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    legOutId,
    legInId,
    realisedRate,
    referenceRateId,
    methodLabel,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ConversionRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.legOutId == this.legOutId &&
          other.legInId == this.legInId &&
          other.realisedRate == this.realisedRate &&
          other.referenceRateId == this.referenceRateId &&
          other.methodLabel == this.methodLabel);
}

class ConversionTableCompanion extends UpdateCompanion<ConversionRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> legOutId;
  final Value<String> legInId;
  final Value<String> realisedRate;
  final Value<String?> referenceRateId;
  final Value<String?> methodLabel;
  final Value<int> rowid;
  const ConversionTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.legOutId = const Value.absent(),
    this.legInId = const Value.absent(),
    this.realisedRate = const Value.absent(),
    this.referenceRateId = const Value.absent(),
    this.methodLabel = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversionTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String legOutId,
    required String legInId,
    required String realisedRate,
    this.referenceRateId = const Value.absent(),
    this.methodLabel = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       legOutId = Value(legOutId),
       legInId = Value(legInId),
       realisedRate = Value(realisedRate);
  static Insertable<ConversionRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? legOutId,
    Expression<String>? legInId,
    Expression<String>? realisedRate,
    Expression<String>? referenceRateId,
    Expression<String>? methodLabel,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (legOutId != null) 'leg_out_id': legOutId,
      if (legInId != null) 'leg_in_id': legInId,
      if (realisedRate != null) 'realised_rate': realisedRate,
      if (referenceRateId != null) 'reference_rate_id': referenceRateId,
      if (methodLabel != null) 'method_label': methodLabel,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversionTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? legOutId,
    Value<String>? legInId,
    Value<String>? realisedRate,
    Value<String?>? referenceRateId,
    Value<String?>? methodLabel,
    Value<int>? rowid,
  }) {
    return ConversionTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      legOutId: legOutId ?? this.legOutId,
      legInId: legInId ?? this.legInId,
      realisedRate: realisedRate ?? this.realisedRate,
      referenceRateId: referenceRateId ?? this.referenceRateId,
      methodLabel: methodLabel ?? this.methodLabel,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ConversionTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ConversionTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $ConversionTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (legOutId.present) {
      map['leg_out_id'] = Variable<String>(legOutId.value);
    }
    if (legInId.present) {
      map['leg_in_id'] = Variable<String>(legInId.value);
    }
    if (realisedRate.present) {
      map['realised_rate'] = Variable<String>(realisedRate.value);
    }
    if (referenceRateId.present) {
      map['reference_rate_id'] = Variable<String>(referenceRateId.value);
    }
    if (methodLabel.present) {
      map['method_label'] = Variable<String>(methodLabel.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversionTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('legOutId: $legOutId, ')
          ..write('legInId: $legInId, ')
          ..write('realisedRate: $realisedRate, ')
          ..write('referenceRateId: $referenceRateId, ')
          ..write('methodLabel: $methodLabel, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CashCountTableTable extends CashCountTable
    with TableInfo<$CashCountTableTable, CashCountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CashCountTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CashCountTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($CashCountTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($CashCountTableTable.$converterdeletedAtn);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> countedOn =
      GeneratedColumn<String>(
        'counted_on',
        aliasedName,
        false,
        check: () => isDay(countedOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($CashCountTableTable.$convertercountedOn);
  static const VerificationMeta _countedMinorMeta = const VerificationMeta(
    'countedMinor',
  );
  @override
  late final GeneratedColumn<int> countedMinor = GeneratedColumn<int>(
    'counted_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _expectedMinorMeta = const VerificationMeta(
    'expectedMinor',
  );
  @override
  late final GeneratedColumn<int> expectedMinor = GeneratedColumn<int>(
    'expected_minor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _adjustmentTransactionIdMeta =
      const VerificationMeta('adjustmentTransactionId');
  @override
  late final GeneratedColumn<String> adjustmentTransactionId =
      GeneratedColumn<String>(
        'adjustment_transaction_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES "transaction" (id)',
        ),
      );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    accountId,
    countedOn,
    countedMinor,
    expectedMinor,
    adjustmentTransactionId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cash_count';
  @override
  VerificationContext validateIntegrity(
    Insertable<CashCountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('counted_minor')) {
      context.handle(
        _countedMinorMeta,
        countedMinor.isAcceptableOrUnknown(
          data['counted_minor']!,
          _countedMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_countedMinorMeta);
    }
    if (data.containsKey('expected_minor')) {
      context.handle(
        _expectedMinorMeta,
        expectedMinor.isAcceptableOrUnknown(
          data['expected_minor']!,
          _expectedMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedMinorMeta);
    }
    if (data.containsKey('adjustment_transaction_id')) {
      context.handle(
        _adjustmentTransactionIdMeta,
        adjustmentTransactionId.isAcceptableOrUnknown(
          data['adjustment_transaction_id']!,
          _adjustmentTransactionIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CashCountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CashCountRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $CashCountTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $CashCountTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $CashCountTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      countedOn: $CashCountTableTable.$convertercountedOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}counted_on'],
        )!,
      ),
      countedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}counted_minor'],
      )!,
      expectedMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_minor'],
      )!,
      adjustmentTransactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}adjustment_transaction_id'],
      ),
    );
  }

  @override
  $CashCountTableTable createAlias(String alias) {
    return $CashCountTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $convertercountedOn = const DayConverter();
  @override
  bool get isStrict => true;
}

class CashCountRow extends DataClass implements Insertable<CashCountRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String accountId;
  final Day countedOn;
  final int countedMinor;
  final int expectedMinor;
  final String? adjustmentTransactionId;
  const CashCountRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.accountId,
    required this.countedOn,
    required this.countedMinor,
    required this.expectedMinor,
    this.adjustmentTransactionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $CashCountTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $CashCountTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $CashCountTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['account_id'] = Variable<String>(accountId);
    {
      map['counted_on'] = Variable<String>(
        $CashCountTableTable.$convertercountedOn.toSql(countedOn),
      );
    }
    map['counted_minor'] = Variable<int>(countedMinor);
    map['expected_minor'] = Variable<int>(expectedMinor);
    if (!nullToAbsent || adjustmentTransactionId != null) {
      map['adjustment_transaction_id'] = Variable<String>(
        adjustmentTransactionId,
      );
    }
    return map;
  }

  CashCountTableCompanion toCompanion(bool nullToAbsent) {
    return CashCountTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      accountId: Value(accountId),
      countedOn: Value(countedOn),
      countedMinor: Value(countedMinor),
      expectedMinor: Value(expectedMinor),
      adjustmentTransactionId: adjustmentTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(adjustmentTransactionId),
    );
  }

  factory CashCountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CashCountRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      accountId: serializer.fromJson<String>(json['accountId']),
      countedOn: serializer.fromJson<Day>(json['countedOn']),
      countedMinor: serializer.fromJson<int>(json['countedMinor']),
      expectedMinor: serializer.fromJson<int>(json['expectedMinor']),
      adjustmentTransactionId: serializer.fromJson<String?>(
        json['adjustmentTransactionId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'accountId': serializer.toJson<String>(accountId),
      'countedOn': serializer.toJson<Day>(countedOn),
      'countedMinor': serializer.toJson<int>(countedMinor),
      'expectedMinor': serializer.toJson<int>(expectedMinor),
      'adjustmentTransactionId': serializer.toJson<String?>(
        adjustmentTransactionId,
      ),
    };
  }

  CashCountRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? accountId,
    Day? countedOn,
    int? countedMinor,
    int? expectedMinor,
    Value<String?> adjustmentTransactionId = const Value.absent(),
  }) => CashCountRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    accountId: accountId ?? this.accountId,
    countedOn: countedOn ?? this.countedOn,
    countedMinor: countedMinor ?? this.countedMinor,
    expectedMinor: expectedMinor ?? this.expectedMinor,
    adjustmentTransactionId: adjustmentTransactionId.present
        ? adjustmentTransactionId.value
        : this.adjustmentTransactionId,
  );
  CashCountRow copyWithCompanion(CashCountTableCompanion data) {
    return CashCountRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      countedOn: data.countedOn.present ? data.countedOn.value : this.countedOn,
      countedMinor: data.countedMinor.present
          ? data.countedMinor.value
          : this.countedMinor,
      expectedMinor: data.expectedMinor.present
          ? data.expectedMinor.value
          : this.expectedMinor,
      adjustmentTransactionId: data.adjustmentTransactionId.present
          ? data.adjustmentTransactionId.value
          : this.adjustmentTransactionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CashCountRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('accountId: $accountId, ')
          ..write('countedOn: $countedOn, ')
          ..write('countedMinor: $countedMinor, ')
          ..write('expectedMinor: $expectedMinor, ')
          ..write('adjustmentTransactionId: $adjustmentTransactionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    accountId,
    countedOn,
    countedMinor,
    expectedMinor,
    adjustmentTransactionId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CashCountRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.accountId == this.accountId &&
          other.countedOn == this.countedOn &&
          other.countedMinor == this.countedMinor &&
          other.expectedMinor == this.expectedMinor &&
          other.adjustmentTransactionId == this.adjustmentTransactionId);
}

class CashCountTableCompanion extends UpdateCompanion<CashCountRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> accountId;
  final Value<Day> countedOn;
  final Value<int> countedMinor;
  final Value<int> expectedMinor;
  final Value<String?> adjustmentTransactionId;
  final Value<int> rowid;
  const CashCountTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.accountId = const Value.absent(),
    this.countedOn = const Value.absent(),
    this.countedMinor = const Value.absent(),
    this.expectedMinor = const Value.absent(),
    this.adjustmentTransactionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CashCountTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String accountId,
    required Day countedOn,
    required int countedMinor,
    required int expectedMinor,
    this.adjustmentTransactionId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       accountId = Value(accountId),
       countedOn = Value(countedOn),
       countedMinor = Value(countedMinor),
       expectedMinor = Value(expectedMinor);
  static Insertable<CashCountRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? accountId,
    Expression<String>? countedOn,
    Expression<int>? countedMinor,
    Expression<int>? expectedMinor,
    Expression<String>? adjustmentTransactionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (accountId != null) 'account_id': accountId,
      if (countedOn != null) 'counted_on': countedOn,
      if (countedMinor != null) 'counted_minor': countedMinor,
      if (expectedMinor != null) 'expected_minor': expectedMinor,
      if (adjustmentTransactionId != null)
        'adjustment_transaction_id': adjustmentTransactionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CashCountTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? accountId,
    Value<Day>? countedOn,
    Value<int>? countedMinor,
    Value<int>? expectedMinor,
    Value<String?>? adjustmentTransactionId,
    Value<int>? rowid,
  }) {
    return CashCountTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      accountId: accountId ?? this.accountId,
      countedOn: countedOn ?? this.countedOn,
      countedMinor: countedMinor ?? this.countedMinor,
      expectedMinor: expectedMinor ?? this.expectedMinor,
      adjustmentTransactionId:
          adjustmentTransactionId ?? this.adjustmentTransactionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $CashCountTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $CashCountTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $CashCountTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (countedOn.present) {
      map['counted_on'] = Variable<String>(
        $CashCountTableTable.$convertercountedOn.toSql(countedOn.value),
      );
    }
    if (countedMinor.present) {
      map['counted_minor'] = Variable<int>(countedMinor.value);
    }
    if (expectedMinor.present) {
      map['expected_minor'] = Variable<int>(expectedMinor.value);
    }
    if (adjustmentTransactionId.present) {
      map['adjustment_transaction_id'] = Variable<String>(
        adjustmentTransactionId.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CashCountTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('accountId: $accountId, ')
          ..write('countedOn: $countedOn, ')
          ..write('countedMinor: $countedMinor, ')
          ..write('expectedMinor: $expectedMinor, ')
          ..write('adjustmentTransactionId: $adjustmentTransactionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FxRateTableTable extends FxRateTable
    with TableInfo<$FxRateTableTable, FxRateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FxRateTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> rateDate =
      GeneratedColumn<String>(
        'rate_date',
        aliasedName,
        false,
        check: () => isDay(rateDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($FxRateTableTable.$converterrateDate);
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> publishedDate =
      GeneratedColumn<String>(
        'published_date',
        aliasedName,
        false,
        check: () => isDay(publishedDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($FxRateTableTable.$converterpublishedDate);
  static const VerificationMeta _baseMeta = const VerificationMeta('base');
  @override
  late final GeneratedColumn<String> base = GeneratedColumn<String>(
    'base',
    aliasedName,
    false,
    check: () => isCurrencyCode(base),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quoteMeta = const VerificationMeta('quote');
  @override
  late final GeneratedColumn<String> quote = GeneratedColumn<String>(
    'quote',
    aliasedName,
    false,
    check: () => isCurrencyCode(quote),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rateMeta = const VerificationMeta('rate');
  @override
  late final GeneratedColumn<String> rate = GeneratedColumn<String>(
    'rate',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publishedValueMeta = const VerificationMeta(
    'publishedValue',
  );
  @override
  late final GeneratedColumn<String> publishedValue = GeneratedColumn<String>(
    'published_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedUnitMeta = const VerificationMeta(
    'publishedUnit',
  );
  @override
  late final GeneratedColumn<int> publishedUnit = GeneratedColumn<int>(
    'published_unit',
    aliasedName,
    true,
    check: () => publishedUnit.isIn(const [1, 10, 100, 1000]),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<FxProvider, String> provider =
      GeneratedColumn<String>(
        'provider',
        aliasedName,
        false,
        check: () => provider.isIn(const ['bct', 'ecb', 'blend', 'user']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<FxProvider>($FxRateTableTable.$converterprovider);
  @override
  late final GeneratedColumnWithTypeConverter<RateKind, String> rateKind =
      GeneratedColumn<String>(
        'rate_kind',
        aliasedName,
        false,
        check: () => rateKind.isIn(const [
          'reference_interbank',
          'reference_cash',
          'indicative',
          'derived',
          'user',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RateKind>($FxRateTableTable.$converterrateKind);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> fetchedAt =
      GeneratedColumn<int>(
        'fetched_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($FxRateTableTable.$converterfetchedAt);
  static const VerificationMeta _isCarriedForwardMeta = const VerificationMeta(
    'isCarriedForward',
  );
  @override
  late final GeneratedColumn<bool> isCarriedForward = GeneratedColumn<bool>(
    'is_carried_forward',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_carried_forward" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    rateDate,
    publishedDate,
    base,
    quote,
    rate,
    publishedValue,
    publishedUnit,
    provider,
    rateKind,
    fetchedAt,
    isCarriedForward,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fx_rate';
  @override
  VerificationContext validateIntegrity(
    Insertable<FxRateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('base')) {
      context.handle(
        _baseMeta,
        base.isAcceptableOrUnknown(data['base']!, _baseMeta),
      );
    } else if (isInserting) {
      context.missing(_baseMeta);
    }
    if (data.containsKey('quote')) {
      context.handle(
        _quoteMeta,
        quote.isAcceptableOrUnknown(data['quote']!, _quoteMeta),
      );
    } else if (isInserting) {
      context.missing(_quoteMeta);
    }
    if (data.containsKey('rate')) {
      context.handle(
        _rateMeta,
        rate.isAcceptableOrUnknown(data['rate']!, _rateMeta),
      );
    } else if (isInserting) {
      context.missing(_rateMeta);
    }
    if (data.containsKey('published_value')) {
      context.handle(
        _publishedValueMeta,
        publishedValue.isAcceptableOrUnknown(
          data['published_value']!,
          _publishedValueMeta,
        ),
      );
    }
    if (data.containsKey('published_unit')) {
      context.handle(
        _publishedUnitMeta,
        publishedUnit.isAcceptableOrUnknown(
          data['published_unit']!,
          _publishedUnitMeta,
        ),
      );
    }
    if (data.containsKey('is_carried_forward')) {
      context.handle(
        _isCarriedForwardMeta,
        isCarriedForward.isAcceptableOrUnknown(
          data['is_carried_forward']!,
          _isCarriedForwardMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isCarriedForwardMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {rateDate, base, quote, provider, rateKind},
  ];
  @override
  FxRateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FxRateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      rateDate: $FxRateTableTable.$converterrateDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}rate_date'],
        )!,
      ),
      publishedDate: $FxRateTableTable.$converterpublishedDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}published_date'],
        )!,
      ),
      base: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base'],
      )!,
      quote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote'],
      )!,
      rate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rate'],
      )!,
      publishedValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}published_value'],
      ),
      publishedUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}published_unit'],
      ),
      provider: $FxRateTableTable.$converterprovider.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}provider'],
        )!,
      ),
      rateKind: $FxRateTableTable.$converterrateKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}rate_kind'],
        )!,
      ),
      fetchedAt: $FxRateTableTable.$converterfetchedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fetched_at'],
        )!,
      ),
      isCarriedForward: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_carried_forward'],
      )!,
    );
  }

  @override
  $FxRateTableTable createAlias(String alias) {
    return $FxRateTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Day, String> $converterrateDate = const DayConverter();
  static TypeConverter<Day, String> $converterpublishedDate =
      const DayConverter();
  static TypeConverter<FxProvider, String> $converterprovider =
      const EnumConverter(FxProvider.values);
  static TypeConverter<RateKind, String> $converterrateKind =
      const EnumConverter(RateKind.values);
  static TypeConverter<DateTime, int> $converterfetchedAt =
      const InstantConverter();
  @override
  bool get isStrict => true;
}

class FxRateRow extends DataClass implements Insertable<FxRateRow> {
  final String id;
  final Day rateDate;
  final Day publishedDate;
  final String base;
  final String quote;
  final String rate;
  final String? publishedValue;
  final int? publishedUnit;
  final FxProvider provider;
  final RateKind rateKind;
  final DateTime fetchedAt;
  final bool isCarriedForward;
  const FxRateRow({
    required this.id,
    required this.rateDate,
    required this.publishedDate,
    required this.base,
    required this.quote,
    required this.rate,
    this.publishedValue,
    this.publishedUnit,
    required this.provider,
    required this.rateKind,
    required this.fetchedAt,
    required this.isCarriedForward,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    {
      map['rate_date'] = Variable<String>(
        $FxRateTableTable.$converterrateDate.toSql(rateDate),
      );
    }
    {
      map['published_date'] = Variable<String>(
        $FxRateTableTable.$converterpublishedDate.toSql(publishedDate),
      );
    }
    map['base'] = Variable<String>(base);
    map['quote'] = Variable<String>(quote);
    map['rate'] = Variable<String>(rate);
    if (!nullToAbsent || publishedValue != null) {
      map['published_value'] = Variable<String>(publishedValue);
    }
    if (!nullToAbsent || publishedUnit != null) {
      map['published_unit'] = Variable<int>(publishedUnit);
    }
    {
      map['provider'] = Variable<String>(
        $FxRateTableTable.$converterprovider.toSql(provider),
      );
    }
    {
      map['rate_kind'] = Variable<String>(
        $FxRateTableTable.$converterrateKind.toSql(rateKind),
      );
    }
    {
      map['fetched_at'] = Variable<int>(
        $FxRateTableTable.$converterfetchedAt.toSql(fetchedAt),
      );
    }
    map['is_carried_forward'] = Variable<bool>(isCarriedForward);
    return map;
  }

  FxRateTableCompanion toCompanion(bool nullToAbsent) {
    return FxRateTableCompanion(
      id: Value(id),
      rateDate: Value(rateDate),
      publishedDate: Value(publishedDate),
      base: Value(base),
      quote: Value(quote),
      rate: Value(rate),
      publishedValue: publishedValue == null && nullToAbsent
          ? const Value.absent()
          : Value(publishedValue),
      publishedUnit: publishedUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(publishedUnit),
      provider: Value(provider),
      rateKind: Value(rateKind),
      fetchedAt: Value(fetchedAt),
      isCarriedForward: Value(isCarriedForward),
    );
  }

  factory FxRateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FxRateRow(
      id: serializer.fromJson<String>(json['id']),
      rateDate: serializer.fromJson<Day>(json['rateDate']),
      publishedDate: serializer.fromJson<Day>(json['publishedDate']),
      base: serializer.fromJson<String>(json['base']),
      quote: serializer.fromJson<String>(json['quote']),
      rate: serializer.fromJson<String>(json['rate']),
      publishedValue: serializer.fromJson<String?>(json['publishedValue']),
      publishedUnit: serializer.fromJson<int?>(json['publishedUnit']),
      provider: serializer.fromJson<FxProvider>(json['provider']),
      rateKind: serializer.fromJson<RateKind>(json['rateKind']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      isCarriedForward: serializer.fromJson<bool>(json['isCarriedForward']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'rateDate': serializer.toJson<Day>(rateDate),
      'publishedDate': serializer.toJson<Day>(publishedDate),
      'base': serializer.toJson<String>(base),
      'quote': serializer.toJson<String>(quote),
      'rate': serializer.toJson<String>(rate),
      'publishedValue': serializer.toJson<String?>(publishedValue),
      'publishedUnit': serializer.toJson<int?>(publishedUnit),
      'provider': serializer.toJson<FxProvider>(provider),
      'rateKind': serializer.toJson<RateKind>(rateKind),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'isCarriedForward': serializer.toJson<bool>(isCarriedForward),
    };
  }

  FxRateRow copyWith({
    String? id,
    Day? rateDate,
    Day? publishedDate,
    String? base,
    String? quote,
    String? rate,
    Value<String?> publishedValue = const Value.absent(),
    Value<int?> publishedUnit = const Value.absent(),
    FxProvider? provider,
    RateKind? rateKind,
    DateTime? fetchedAt,
    bool? isCarriedForward,
  }) => FxRateRow(
    id: id ?? this.id,
    rateDate: rateDate ?? this.rateDate,
    publishedDate: publishedDate ?? this.publishedDate,
    base: base ?? this.base,
    quote: quote ?? this.quote,
    rate: rate ?? this.rate,
    publishedValue: publishedValue.present
        ? publishedValue.value
        : this.publishedValue,
    publishedUnit: publishedUnit.present
        ? publishedUnit.value
        : this.publishedUnit,
    provider: provider ?? this.provider,
    rateKind: rateKind ?? this.rateKind,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    isCarriedForward: isCarriedForward ?? this.isCarriedForward,
  );
  FxRateRow copyWithCompanion(FxRateTableCompanion data) {
    return FxRateRow(
      id: data.id.present ? data.id.value : this.id,
      rateDate: data.rateDate.present ? data.rateDate.value : this.rateDate,
      publishedDate: data.publishedDate.present
          ? data.publishedDate.value
          : this.publishedDate,
      base: data.base.present ? data.base.value : this.base,
      quote: data.quote.present ? data.quote.value : this.quote,
      rate: data.rate.present ? data.rate.value : this.rate,
      publishedValue: data.publishedValue.present
          ? data.publishedValue.value
          : this.publishedValue,
      publishedUnit: data.publishedUnit.present
          ? data.publishedUnit.value
          : this.publishedUnit,
      provider: data.provider.present ? data.provider.value : this.provider,
      rateKind: data.rateKind.present ? data.rateKind.value : this.rateKind,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      isCarriedForward: data.isCarriedForward.present
          ? data.isCarriedForward.value
          : this.isCarriedForward,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FxRateRow(')
          ..write('id: $id, ')
          ..write('rateDate: $rateDate, ')
          ..write('publishedDate: $publishedDate, ')
          ..write('base: $base, ')
          ..write('quote: $quote, ')
          ..write('rate: $rate, ')
          ..write('publishedValue: $publishedValue, ')
          ..write('publishedUnit: $publishedUnit, ')
          ..write('provider: $provider, ')
          ..write('rateKind: $rateKind, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('isCarriedForward: $isCarriedForward')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    rateDate,
    publishedDate,
    base,
    quote,
    rate,
    publishedValue,
    publishedUnit,
    provider,
    rateKind,
    fetchedAt,
    isCarriedForward,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FxRateRow &&
          other.id == this.id &&
          other.rateDate == this.rateDate &&
          other.publishedDate == this.publishedDate &&
          other.base == this.base &&
          other.quote == this.quote &&
          other.rate == this.rate &&
          other.publishedValue == this.publishedValue &&
          other.publishedUnit == this.publishedUnit &&
          other.provider == this.provider &&
          other.rateKind == this.rateKind &&
          other.fetchedAt == this.fetchedAt &&
          other.isCarriedForward == this.isCarriedForward);
}

class FxRateTableCompanion extends UpdateCompanion<FxRateRow> {
  final Value<String> id;
  final Value<Day> rateDate;
  final Value<Day> publishedDate;
  final Value<String> base;
  final Value<String> quote;
  final Value<String> rate;
  final Value<String?> publishedValue;
  final Value<int?> publishedUnit;
  final Value<FxProvider> provider;
  final Value<RateKind> rateKind;
  final Value<DateTime> fetchedAt;
  final Value<bool> isCarriedForward;
  final Value<int> rowid;
  const FxRateTableCompanion({
    this.id = const Value.absent(),
    this.rateDate = const Value.absent(),
    this.publishedDate = const Value.absent(),
    this.base = const Value.absent(),
    this.quote = const Value.absent(),
    this.rate = const Value.absent(),
    this.publishedValue = const Value.absent(),
    this.publishedUnit = const Value.absent(),
    this.provider = const Value.absent(),
    this.rateKind = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.isCarriedForward = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FxRateTableCompanion.insert({
    required String id,
    required Day rateDate,
    required Day publishedDate,
    required String base,
    required String quote,
    required String rate,
    this.publishedValue = const Value.absent(),
    this.publishedUnit = const Value.absent(),
    required FxProvider provider,
    required RateKind rateKind,
    required DateTime fetchedAt,
    required bool isCarriedForward,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       rateDate = Value(rateDate),
       publishedDate = Value(publishedDate),
       base = Value(base),
       quote = Value(quote),
       rate = Value(rate),
       provider = Value(provider),
       rateKind = Value(rateKind),
       fetchedAt = Value(fetchedAt),
       isCarriedForward = Value(isCarriedForward);
  static Insertable<FxRateRow> custom({
    Expression<String>? id,
    Expression<String>? rateDate,
    Expression<String>? publishedDate,
    Expression<String>? base,
    Expression<String>? quote,
    Expression<String>? rate,
    Expression<String>? publishedValue,
    Expression<int>? publishedUnit,
    Expression<String>? provider,
    Expression<String>? rateKind,
    Expression<int>? fetchedAt,
    Expression<bool>? isCarriedForward,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (rateDate != null) 'rate_date': rateDate,
      if (publishedDate != null) 'published_date': publishedDate,
      if (base != null) 'base': base,
      if (quote != null) 'quote': quote,
      if (rate != null) 'rate': rate,
      if (publishedValue != null) 'published_value': publishedValue,
      if (publishedUnit != null) 'published_unit': publishedUnit,
      if (provider != null) 'provider': provider,
      if (rateKind != null) 'rate_kind': rateKind,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (isCarriedForward != null) 'is_carried_forward': isCarriedForward,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FxRateTableCompanion copyWith({
    Value<String>? id,
    Value<Day>? rateDate,
    Value<Day>? publishedDate,
    Value<String>? base,
    Value<String>? quote,
    Value<String>? rate,
    Value<String?>? publishedValue,
    Value<int?>? publishedUnit,
    Value<FxProvider>? provider,
    Value<RateKind>? rateKind,
    Value<DateTime>? fetchedAt,
    Value<bool>? isCarriedForward,
    Value<int>? rowid,
  }) {
    return FxRateTableCompanion(
      id: id ?? this.id,
      rateDate: rateDate ?? this.rateDate,
      publishedDate: publishedDate ?? this.publishedDate,
      base: base ?? this.base,
      quote: quote ?? this.quote,
      rate: rate ?? this.rate,
      publishedValue: publishedValue ?? this.publishedValue,
      publishedUnit: publishedUnit ?? this.publishedUnit,
      provider: provider ?? this.provider,
      rateKind: rateKind ?? this.rateKind,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      isCarriedForward: isCarriedForward ?? this.isCarriedForward,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (rateDate.present) {
      map['rate_date'] = Variable<String>(
        $FxRateTableTable.$converterrateDate.toSql(rateDate.value),
      );
    }
    if (publishedDate.present) {
      map['published_date'] = Variable<String>(
        $FxRateTableTable.$converterpublishedDate.toSql(publishedDate.value),
      );
    }
    if (base.present) {
      map['base'] = Variable<String>(base.value);
    }
    if (quote.present) {
      map['quote'] = Variable<String>(quote.value);
    }
    if (rate.present) {
      map['rate'] = Variable<String>(rate.value);
    }
    if (publishedValue.present) {
      map['published_value'] = Variable<String>(publishedValue.value);
    }
    if (publishedUnit.present) {
      map['published_unit'] = Variable<int>(publishedUnit.value);
    }
    if (provider.present) {
      map['provider'] = Variable<String>(
        $FxRateTableTable.$converterprovider.toSql(provider.value),
      );
    }
    if (rateKind.present) {
      map['rate_kind'] = Variable<String>(
        $FxRateTableTable.$converterrateKind.toSql(rateKind.value),
      );
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<int>(
        $FxRateTableTable.$converterfetchedAt.toSql(fetchedAt.value),
      );
    }
    if (isCarriedForward.present) {
      map['is_carried_forward'] = Variable<bool>(isCarriedForward.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FxRateTableCompanion(')
          ..write('id: $id, ')
          ..write('rateDate: $rateDate, ')
          ..write('publishedDate: $publishedDate, ')
          ..write('base: $base, ')
          ..write('quote: $quote, ')
          ..write('rate: $rate, ')
          ..write('publishedValue: $publishedValue, ')
          ..write('publishedUnit: $publishedUnit, ')
          ..write('provider: $provider, ')
          ..write('rateKind: $rateKind, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('isCarriedForward: $isCarriedForward, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportProfileTableTable extends ImportProfileTable
    with TableInfo<$ImportProfileTableTable, ImportProfileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportProfileTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImportProfileTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImportProfileTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ImportProfileTableTable.$converterdeletedAtn);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ImportKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        check: () => kind.isIn(const ['statement', 'migration']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ImportKind>($ImportProfileTableTable.$converterkind);
  static const VerificationMeta _presetKeyMeta = const VerificationMeta(
    'presetKey',
  );
  @override
  late final GeneratedColumn<String> presetKey = GeneratedColumn<String>(
    'preset_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ImportFormat, String> format =
      GeneratedColumn<String>(
        'format',
        aliasedName,
        false,
        check: () => format.isIn(const ['csv', 'xlsx']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ImportFormat>($ImportProfileTableTable.$converterformat);
  static const VerificationMeta _encodingMeta = const VerificationMeta(
    'encoding',
  );
  @override
  late final GeneratedColumn<String> encoding = GeneratedColumn<String>(
    'encoding',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _delimiterMeta = const VerificationMeta(
    'delimiter',
  );
  @override
  late final GeneratedColumn<String> delimiter = GeneratedColumn<String>(
    'delimiter',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _decimalSepMeta = const VerificationMeta(
    'decimalSep',
  );
  @override
  late final GeneratedColumn<String> decimalSep = GeneratedColumn<String>(
    'decimal_sep',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dateFormatMeta = const VerificationMeta(
    'dateFormat',
  );
  @override
  late final GeneratedColumn<String> dateFormat = GeneratedColumn<String>(
    'date_format',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skipRowsMeta = const VerificationMeta(
    'skipRows',
  );
  @override
  late final GeneratedColumn<int> skipRows = GeneratedColumn<int>(
    'skip_rows',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SignConvention, String>
  signConvention =
      GeneratedColumn<String>(
        'sign_convention',
        aliasedName,
        false,
        check: () => signConvention.isIn(const [
          'signed',
          'debit_credit_columns',
          'inverted',
          'direction_column',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SignConvention>(
        $ImportProfileTableTable.$convertersignConvention,
      );
  static const VerificationMeta _columnMapMeta = const VerificationMeta(
    'columnMap',
  );
  @override
  late final GeneratedColumn<String> columnMap = GeneratedColumn<String>(
    'column_map',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeValuesMeta = const VerificationMeta(
    'typeValues',
  );
  @override
  late final GeneratedColumn<String> typeValues = GeneratedColumn<String>(
    'type_values',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
    kind,
    presetKey,
    accountId,
    format,
    encoding,
    delimiter,
    decimalSep,
    dateFormat,
    skipRows,
    signConvention,
    columnMap,
    typeValues,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_profile';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportProfileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('preset_key')) {
      context.handle(
        _presetKeyMeta,
        presetKey.isAcceptableOrUnknown(data['preset_key']!, _presetKeyMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('encoding')) {
      context.handle(
        _encodingMeta,
        encoding.isAcceptableOrUnknown(data['encoding']!, _encodingMeta),
      );
    }
    if (data.containsKey('delimiter')) {
      context.handle(
        _delimiterMeta,
        delimiter.isAcceptableOrUnknown(data['delimiter']!, _delimiterMeta),
      );
    }
    if (data.containsKey('decimal_sep')) {
      context.handle(
        _decimalSepMeta,
        decimalSep.isAcceptableOrUnknown(data['decimal_sep']!, _decimalSepMeta),
      );
    }
    if (data.containsKey('date_format')) {
      context.handle(
        _dateFormatMeta,
        dateFormat.isAcceptableOrUnknown(data['date_format']!, _dateFormatMeta),
      );
    }
    if (data.containsKey('skip_rows')) {
      context.handle(
        _skipRowsMeta,
        skipRows.isAcceptableOrUnknown(data['skip_rows']!, _skipRowsMeta),
      );
    } else if (isInserting) {
      context.missing(_skipRowsMeta);
    }
    if (data.containsKey('column_map')) {
      context.handle(
        _columnMapMeta,
        columnMap.isAcceptableOrUnknown(data['column_map']!, _columnMapMeta),
      );
    } else if (isInserting) {
      context.missing(_columnMapMeta);
    }
    if (data.containsKey('type_values')) {
      context.handle(
        _typeValuesMeta,
        typeValues.isAcceptableOrUnknown(data['type_values']!, _typeValuesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportProfileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportProfileRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $ImportProfileTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $ImportProfileTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $ImportProfileTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      kind: $ImportProfileTableTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      presetKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preset_key'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      format: $ImportProfileTableTable.$converterformat.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}format'],
        )!,
      ),
      encoding: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}encoding'],
      ),
      delimiter: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}delimiter'],
      ),
      decimalSep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}decimal_sep'],
      ),
      dateFormat: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_format'],
      ),
      skipRows: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}skip_rows'],
      )!,
      signConvention: $ImportProfileTableTable.$convertersignConvention.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sign_convention'],
        )!,
      ),
      columnMap: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}column_map'],
      )!,
      typeValues: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type_values'],
      ),
    );
  }

  @override
  $ImportProfileTableTable createAlias(String alias) {
    return $ImportProfileTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<ImportKind, String> $converterkind = const EnumConverter(
    ImportKind.values,
  );
  static TypeConverter<ImportFormat, String> $converterformat =
      const EnumConverter(ImportFormat.values);
  static TypeConverter<SignConvention, String> $convertersignConvention =
      const EnumConverter(SignConvention.values);
  @override
  bool get isStrict => true;
}

class ImportProfileRow extends DataClass
    implements Insertable<ImportProfileRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String name;
  final ImportKind kind;
  final String? presetKey;
  final String? accountId;
  final ImportFormat format;
  final String? encoding;
  final String? delimiter;
  final String? decimalSep;
  final String? dateFormat;
  final int skipRows;
  final SignConvention signConvention;
  final String columnMap;
  final String? typeValues;
  const ImportProfileRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.name,
    required this.kind,
    this.presetKey,
    this.accountId,
    required this.format,
    this.encoding,
    this.delimiter,
    this.decimalSep,
    this.dateFormat,
    required this.skipRows,
    required this.signConvention,
    required this.columnMap,
    this.typeValues,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $ImportProfileTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $ImportProfileTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $ImportProfileTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['name'] = Variable<String>(name);
    {
      map['kind'] = Variable<String>(
        $ImportProfileTableTable.$converterkind.toSql(kind),
      );
    }
    if (!nullToAbsent || presetKey != null) {
      map['preset_key'] = Variable<String>(presetKey);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    {
      map['format'] = Variable<String>(
        $ImportProfileTableTable.$converterformat.toSql(format),
      );
    }
    if (!nullToAbsent || encoding != null) {
      map['encoding'] = Variable<String>(encoding);
    }
    if (!nullToAbsent || delimiter != null) {
      map['delimiter'] = Variable<String>(delimiter);
    }
    if (!nullToAbsent || decimalSep != null) {
      map['decimal_sep'] = Variable<String>(decimalSep);
    }
    if (!nullToAbsent || dateFormat != null) {
      map['date_format'] = Variable<String>(dateFormat);
    }
    map['skip_rows'] = Variable<int>(skipRows);
    {
      map['sign_convention'] = Variable<String>(
        $ImportProfileTableTable.$convertersignConvention.toSql(signConvention),
      );
    }
    map['column_map'] = Variable<String>(columnMap);
    if (!nullToAbsent || typeValues != null) {
      map['type_values'] = Variable<String>(typeValues);
    }
    return map;
  }

  ImportProfileTableCompanion toCompanion(bool nullToAbsent) {
    return ImportProfileTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      kind: Value(kind),
      presetKey: presetKey == null && nullToAbsent
          ? const Value.absent()
          : Value(presetKey),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      format: Value(format),
      encoding: encoding == null && nullToAbsent
          ? const Value.absent()
          : Value(encoding),
      delimiter: delimiter == null && nullToAbsent
          ? const Value.absent()
          : Value(delimiter),
      decimalSep: decimalSep == null && nullToAbsent
          ? const Value.absent()
          : Value(decimalSep),
      dateFormat: dateFormat == null && nullToAbsent
          ? const Value.absent()
          : Value(dateFormat),
      skipRows: Value(skipRows),
      signConvention: Value(signConvention),
      columnMap: Value(columnMap),
      typeValues: typeValues == null && nullToAbsent
          ? const Value.absent()
          : Value(typeValues),
    );
  }

  factory ImportProfileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportProfileRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      kind: serializer.fromJson<ImportKind>(json['kind']),
      presetKey: serializer.fromJson<String?>(json['presetKey']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      format: serializer.fromJson<ImportFormat>(json['format']),
      encoding: serializer.fromJson<String?>(json['encoding']),
      delimiter: serializer.fromJson<String?>(json['delimiter']),
      decimalSep: serializer.fromJson<String?>(json['decimalSep']),
      dateFormat: serializer.fromJson<String?>(json['dateFormat']),
      skipRows: serializer.fromJson<int>(json['skipRows']),
      signConvention: serializer.fromJson<SignConvention>(
        json['signConvention'],
      ),
      columnMap: serializer.fromJson<String>(json['columnMap']),
      typeValues: serializer.fromJson<String?>(json['typeValues']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'kind': serializer.toJson<ImportKind>(kind),
      'presetKey': serializer.toJson<String?>(presetKey),
      'accountId': serializer.toJson<String?>(accountId),
      'format': serializer.toJson<ImportFormat>(format),
      'encoding': serializer.toJson<String?>(encoding),
      'delimiter': serializer.toJson<String?>(delimiter),
      'decimalSep': serializer.toJson<String?>(decimalSep),
      'dateFormat': serializer.toJson<String?>(dateFormat),
      'skipRows': serializer.toJson<int>(skipRows),
      'signConvention': serializer.toJson<SignConvention>(signConvention),
      'columnMap': serializer.toJson<String>(columnMap),
      'typeValues': serializer.toJson<String?>(typeValues),
    };
  }

  ImportProfileRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? name,
    ImportKind? kind,
    Value<String?> presetKey = const Value.absent(),
    Value<String?> accountId = const Value.absent(),
    ImportFormat? format,
    Value<String?> encoding = const Value.absent(),
    Value<String?> delimiter = const Value.absent(),
    Value<String?> decimalSep = const Value.absent(),
    Value<String?> dateFormat = const Value.absent(),
    int? skipRows,
    SignConvention? signConvention,
    String? columnMap,
    Value<String?> typeValues = const Value.absent(),
  }) => ImportProfileRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
    kind: kind ?? this.kind,
    presetKey: presetKey.present ? presetKey.value : this.presetKey,
    accountId: accountId.present ? accountId.value : this.accountId,
    format: format ?? this.format,
    encoding: encoding.present ? encoding.value : this.encoding,
    delimiter: delimiter.present ? delimiter.value : this.delimiter,
    decimalSep: decimalSep.present ? decimalSep.value : this.decimalSep,
    dateFormat: dateFormat.present ? dateFormat.value : this.dateFormat,
    skipRows: skipRows ?? this.skipRows,
    signConvention: signConvention ?? this.signConvention,
    columnMap: columnMap ?? this.columnMap,
    typeValues: typeValues.present ? typeValues.value : this.typeValues,
  );
  ImportProfileRow copyWithCompanion(ImportProfileTableCompanion data) {
    return ImportProfileRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      kind: data.kind.present ? data.kind.value : this.kind,
      presetKey: data.presetKey.present ? data.presetKey.value : this.presetKey,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      format: data.format.present ? data.format.value : this.format,
      encoding: data.encoding.present ? data.encoding.value : this.encoding,
      delimiter: data.delimiter.present ? data.delimiter.value : this.delimiter,
      decimalSep: data.decimalSep.present
          ? data.decimalSep.value
          : this.decimalSep,
      dateFormat: data.dateFormat.present
          ? data.dateFormat.value
          : this.dateFormat,
      skipRows: data.skipRows.present ? data.skipRows.value : this.skipRows,
      signConvention: data.signConvention.present
          ? data.signConvention.value
          : this.signConvention,
      columnMap: data.columnMap.present ? data.columnMap.value : this.columnMap,
      typeValues: data.typeValues.present
          ? data.typeValues.value
          : this.typeValues,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportProfileRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('presetKey: $presetKey, ')
          ..write('accountId: $accountId, ')
          ..write('format: $format, ')
          ..write('encoding: $encoding, ')
          ..write('delimiter: $delimiter, ')
          ..write('decimalSep: $decimalSep, ')
          ..write('dateFormat: $dateFormat, ')
          ..write('skipRows: $skipRows, ')
          ..write('signConvention: $signConvention, ')
          ..write('columnMap: $columnMap, ')
          ..write('typeValues: $typeValues')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
    kind,
    presetKey,
    accountId,
    format,
    encoding,
    delimiter,
    decimalSep,
    dateFormat,
    skipRows,
    signConvention,
    columnMap,
    typeValues,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportProfileRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.kind == this.kind &&
          other.presetKey == this.presetKey &&
          other.accountId == this.accountId &&
          other.format == this.format &&
          other.encoding == this.encoding &&
          other.delimiter == this.delimiter &&
          other.decimalSep == this.decimalSep &&
          other.dateFormat == this.dateFormat &&
          other.skipRows == this.skipRows &&
          other.signConvention == this.signConvention &&
          other.columnMap == this.columnMap &&
          other.typeValues == this.typeValues);
}

class ImportProfileTableCompanion extends UpdateCompanion<ImportProfileRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> name;
  final Value<ImportKind> kind;
  final Value<String?> presetKey;
  final Value<String?> accountId;
  final Value<ImportFormat> format;
  final Value<String?> encoding;
  final Value<String?> delimiter;
  final Value<String?> decimalSep;
  final Value<String?> dateFormat;
  final Value<int> skipRows;
  final Value<SignConvention> signConvention;
  final Value<String> columnMap;
  final Value<String?> typeValues;
  final Value<int> rowid;
  const ImportProfileTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.kind = const Value.absent(),
    this.presetKey = const Value.absent(),
    this.accountId = const Value.absent(),
    this.format = const Value.absent(),
    this.encoding = const Value.absent(),
    this.delimiter = const Value.absent(),
    this.decimalSep = const Value.absent(),
    this.dateFormat = const Value.absent(),
    this.skipRows = const Value.absent(),
    this.signConvention = const Value.absent(),
    this.columnMap = const Value.absent(),
    this.typeValues = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportProfileTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String name,
    required ImportKind kind,
    this.presetKey = const Value.absent(),
    this.accountId = const Value.absent(),
    required ImportFormat format,
    this.encoding = const Value.absent(),
    this.delimiter = const Value.absent(),
    this.decimalSep = const Value.absent(),
    this.dateFormat = const Value.absent(),
    required int skipRows,
    required SignConvention signConvention,
    required String columnMap,
    this.typeValues = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       name = Value(name),
       kind = Value(kind),
       format = Value(format),
       skipRows = Value(skipRows),
       signConvention = Value(signConvention),
       columnMap = Value(columnMap);
  static Insertable<ImportProfileRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? kind,
    Expression<String>? presetKey,
    Expression<String>? accountId,
    Expression<String>? format,
    Expression<String>? encoding,
    Expression<String>? delimiter,
    Expression<String>? decimalSep,
    Expression<String>? dateFormat,
    Expression<int>? skipRows,
    Expression<String>? signConvention,
    Expression<String>? columnMap,
    Expression<String>? typeValues,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (kind != null) 'kind': kind,
      if (presetKey != null) 'preset_key': presetKey,
      if (accountId != null) 'account_id': accountId,
      if (format != null) 'format': format,
      if (encoding != null) 'encoding': encoding,
      if (delimiter != null) 'delimiter': delimiter,
      if (decimalSep != null) 'decimal_sep': decimalSep,
      if (dateFormat != null) 'date_format': dateFormat,
      if (skipRows != null) 'skip_rows': skipRows,
      if (signConvention != null) 'sign_convention': signConvention,
      if (columnMap != null) 'column_map': columnMap,
      if (typeValues != null) 'type_values': typeValues,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportProfileTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? name,
    Value<ImportKind>? kind,
    Value<String?>? presetKey,
    Value<String?>? accountId,
    Value<ImportFormat>? format,
    Value<String?>? encoding,
    Value<String?>? delimiter,
    Value<String?>? decimalSep,
    Value<String?>? dateFormat,
    Value<int>? skipRows,
    Value<SignConvention>? signConvention,
    Value<String>? columnMap,
    Value<String?>? typeValues,
    Value<int>? rowid,
  }) {
    return ImportProfileTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      presetKey: presetKey ?? this.presetKey,
      accountId: accountId ?? this.accountId,
      format: format ?? this.format,
      encoding: encoding ?? this.encoding,
      delimiter: delimiter ?? this.delimiter,
      decimalSep: decimalSep ?? this.decimalSep,
      dateFormat: dateFormat ?? this.dateFormat,
      skipRows: skipRows ?? this.skipRows,
      signConvention: signConvention ?? this.signConvention,
      columnMap: columnMap ?? this.columnMap,
      typeValues: typeValues ?? this.typeValues,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ImportProfileTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ImportProfileTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $ImportProfileTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $ImportProfileTableTable.$converterkind.toSql(kind.value),
      );
    }
    if (presetKey.present) {
      map['preset_key'] = Variable<String>(presetKey.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(
        $ImportProfileTableTable.$converterformat.toSql(format.value),
      );
    }
    if (encoding.present) {
      map['encoding'] = Variable<String>(encoding.value);
    }
    if (delimiter.present) {
      map['delimiter'] = Variable<String>(delimiter.value);
    }
    if (decimalSep.present) {
      map['decimal_sep'] = Variable<String>(decimalSep.value);
    }
    if (dateFormat.present) {
      map['date_format'] = Variable<String>(dateFormat.value);
    }
    if (skipRows.present) {
      map['skip_rows'] = Variable<int>(skipRows.value);
    }
    if (signConvention.present) {
      map['sign_convention'] = Variable<String>(
        $ImportProfileTableTable.$convertersignConvention.toSql(
          signConvention.value,
        ),
      );
    }
    if (columnMap.present) {
      map['column_map'] = Variable<String>(columnMap.value);
    }
    if (typeValues.present) {
      map['type_values'] = Variable<String>(typeValues.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportProfileTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('kind: $kind, ')
          ..write('presetKey: $presetKey, ')
          ..write('accountId: $accountId, ')
          ..write('format: $format, ')
          ..write('encoding: $encoding, ')
          ..write('delimiter: $delimiter, ')
          ..write('decimalSep: $decimalSep, ')
          ..write('dateFormat: $dateFormat, ')
          ..write('skipRows: $skipRows, ')
          ..write('signConvention: $signConvention, ')
          ..write('columnMap: $columnMap, ')
          ..write('typeValues: $typeValues, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportBatchTableTable extends ImportBatchTable
    with TableInfo<$ImportBatchTableTable, ImportBatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportBatchTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImportBatchTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImportBatchTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ImportBatchTableTable.$converterdeletedAtn);
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES import_profile (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<ImportKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        check: () => kind.isIn(const ['statement', 'migration']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ImportKind>($ImportBatchTableTable.$converterkind);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileSha256Meta = const VerificationMeta(
    'fileSha256',
  );
  @override
  late final GeneratedColumn<String> fileSha256 = GeneratedColumn<String>(
    'file_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> importedAt =
      GeneratedColumn<int>(
        'imported_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImportBatchTableTable.$converterimportedAt);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> periodStart =
      GeneratedColumn<String>(
        'period_start',
        aliasedName,
        true,
        check: () => isDay(periodStart),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($ImportBatchTableTable.$converterperiodStartn);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> periodEnd =
      GeneratedColumn<String>(
        'period_end',
        aliasedName,
        true,
        check: () => isDay(periodEnd),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($ImportBatchTableTable.$converterperiodEndn);
  static const VerificationMeta _rowCountMeta = const VerificationMeta(
    'rowCount',
  );
  @override
  late final GeneratedColumn<int> rowCount = GeneratedColumn<int>(
    'row_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdCountMeta = const VerificationMeta(
    'createdCount',
  );
  @override
  late final GeneratedColumn<int> createdCount = GeneratedColumn<int>(
    'created_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _duplicateCountMeta = const VerificationMeta(
    'duplicateCount',
  );
  @override
  late final GeneratedColumn<int> duplicateCount = GeneratedColumn<int>(
    'duplicate_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _matchedCountMeta = const VerificationMeta(
    'matchedCount',
  );
  @override
  late final GeneratedColumn<int> matchedCount = GeneratedColumn<int>(
    'matched_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _leftOutCountMeta = const VerificationMeta(
    'leftOutCount',
  );
  @override
  late final GeneratedColumn<int> leftOutCount = GeneratedColumn<int>(
    'left_out_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAccountCountMeta =
      const VerificationMeta('createdAccountCount');
  @override
  late final GeneratedColumn<int> createdAccountCount = GeneratedColumn<int>(
    'created_account_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdCategoryCountMeta =
      const VerificationMeta('createdCategoryCount');
  @override
  late final GeneratedColumn<int> createdCategoryCount = GeneratedColumn<int>(
    'created_category_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _coverageBpMeta = const VerificationMeta(
    'coverageBp',
  );
  @override
  late final GeneratedColumn<int> coverageBp = GeneratedColumn<int>(
    'coverage_bp',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    profileId,
    kind,
    accountId,
    fileName,
    fileSha256,
    importedAt,
    periodStart,
    periodEnd,
    rowCount,
    createdCount,
    duplicateCount,
    matchedCount,
    leftOutCount,
    createdAccountCount,
    createdCategoryCount,
    coverageBp,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_batch';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportBatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('file_sha256')) {
      context.handle(
        _fileSha256Meta,
        fileSha256.isAcceptableOrUnknown(data['file_sha256']!, _fileSha256Meta),
      );
    } else if (isInserting) {
      context.missing(_fileSha256Meta);
    }
    if (data.containsKey('row_count')) {
      context.handle(
        _rowCountMeta,
        rowCount.isAcceptableOrUnknown(data['row_count']!, _rowCountMeta),
      );
    } else if (isInserting) {
      context.missing(_rowCountMeta);
    }
    if (data.containsKey('created_count')) {
      context.handle(
        _createdCountMeta,
        createdCount.isAcceptableOrUnknown(
          data['created_count']!,
          _createdCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdCountMeta);
    }
    if (data.containsKey('duplicate_count')) {
      context.handle(
        _duplicateCountMeta,
        duplicateCount.isAcceptableOrUnknown(
          data['duplicate_count']!,
          _duplicateCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_duplicateCountMeta);
    }
    if (data.containsKey('matched_count')) {
      context.handle(
        _matchedCountMeta,
        matchedCount.isAcceptableOrUnknown(
          data['matched_count']!,
          _matchedCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_matchedCountMeta);
    }
    if (data.containsKey('left_out_count')) {
      context.handle(
        _leftOutCountMeta,
        leftOutCount.isAcceptableOrUnknown(
          data['left_out_count']!,
          _leftOutCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_leftOutCountMeta);
    }
    if (data.containsKey('created_account_count')) {
      context.handle(
        _createdAccountCountMeta,
        createdAccountCount.isAcceptableOrUnknown(
          data['created_account_count']!,
          _createdAccountCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAccountCountMeta);
    }
    if (data.containsKey('created_category_count')) {
      context.handle(
        _createdCategoryCountMeta,
        createdCategoryCount.isAcceptableOrUnknown(
          data['created_category_count']!,
          _createdCategoryCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdCategoryCountMeta);
    }
    if (data.containsKey('coverage_bp')) {
      context.handle(
        _coverageBpMeta,
        coverageBp.isAcceptableOrUnknown(data['coverage_bp']!, _coverageBpMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportBatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportBatchRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $ImportBatchTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $ImportBatchTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $ImportBatchTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      ),
      kind: $ImportBatchTableTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      fileSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_sha256'],
      )!,
      importedAt: $ImportBatchTableTable.$converterimportedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}imported_at'],
        )!,
      ),
      periodStart: $ImportBatchTableTable.$converterperiodStartn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}period_start'],
        ),
      ),
      periodEnd: $ImportBatchTableTable.$converterperiodEndn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}period_end'],
        ),
      ),
      rowCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}row_count'],
      )!,
      createdCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_count'],
      )!,
      duplicateCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duplicate_count'],
      )!,
      matchedCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}matched_count'],
      )!,
      leftOutCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}left_out_count'],
      )!,
      createdAccountCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_account_count'],
      )!,
      createdCategoryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_category_count'],
      )!,
      coverageBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}coverage_bp'],
      ),
    );
  }

  @override
  $ImportBatchTableTable createAlias(String alias) {
    return $ImportBatchTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<ImportKind, String> $converterkind = const EnumConverter(
    ImportKind.values,
  );
  static TypeConverter<DateTime, int> $converterimportedAt =
      const InstantConverter();
  static TypeConverter<Day, String> $converterperiodStart =
      const DayConverter();
  static TypeConverter<Day?, String?> $converterperiodStartn =
      NullAwareTypeConverter.wrap($converterperiodStart);
  static TypeConverter<Day, String> $converterperiodEnd = const DayConverter();
  static TypeConverter<Day?, String?> $converterperiodEndn =
      NullAwareTypeConverter.wrap($converterperiodEnd);
  @override
  bool get isStrict => true;
}

class ImportBatchRow extends DataClass implements Insertable<ImportBatchRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? profileId;
  final ImportKind kind;
  final String? accountId;
  final String fileName;
  final String fileSha256;
  final DateTime importedAt;
  final Day? periodStart;
  final Day? periodEnd;
  final int rowCount;
  final int createdCount;
  final int duplicateCount;
  final int matchedCount;
  final int leftOutCount;
  final int createdAccountCount;
  final int createdCategoryCount;

  /// Null when the file held no money, and for a `migration`.
  final int? coverageBp;
  const ImportBatchRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.profileId,
    required this.kind,
    this.accountId,
    required this.fileName,
    required this.fileSha256,
    required this.importedAt,
    this.periodStart,
    this.periodEnd,
    required this.rowCount,
    required this.createdCount,
    required this.duplicateCount,
    required this.matchedCount,
    required this.leftOutCount,
    required this.createdAccountCount,
    required this.createdCategoryCount,
    this.coverageBp,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $ImportBatchTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $ImportBatchTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $ImportBatchTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    if (!nullToAbsent || profileId != null) {
      map['profile_id'] = Variable<String>(profileId);
    }
    {
      map['kind'] = Variable<String>(
        $ImportBatchTableTable.$converterkind.toSql(kind),
      );
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    map['file_name'] = Variable<String>(fileName);
    map['file_sha256'] = Variable<String>(fileSha256);
    {
      map['imported_at'] = Variable<int>(
        $ImportBatchTableTable.$converterimportedAt.toSql(importedAt),
      );
    }
    if (!nullToAbsent || periodStart != null) {
      map['period_start'] = Variable<String>(
        $ImportBatchTableTable.$converterperiodStartn.toSql(periodStart),
      );
    }
    if (!nullToAbsent || periodEnd != null) {
      map['period_end'] = Variable<String>(
        $ImportBatchTableTable.$converterperiodEndn.toSql(periodEnd),
      );
    }
    map['row_count'] = Variable<int>(rowCount);
    map['created_count'] = Variable<int>(createdCount);
    map['duplicate_count'] = Variable<int>(duplicateCount);
    map['matched_count'] = Variable<int>(matchedCount);
    map['left_out_count'] = Variable<int>(leftOutCount);
    map['created_account_count'] = Variable<int>(createdAccountCount);
    map['created_category_count'] = Variable<int>(createdCategoryCount);
    if (!nullToAbsent || coverageBp != null) {
      map['coverage_bp'] = Variable<int>(coverageBp);
    }
    return map;
  }

  ImportBatchTableCompanion toCompanion(bool nullToAbsent) {
    return ImportBatchTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      profileId: profileId == null && nullToAbsent
          ? const Value.absent()
          : Value(profileId),
      kind: Value(kind),
      accountId: accountId == null && nullToAbsent
          ? const Value.absent()
          : Value(accountId),
      fileName: Value(fileName),
      fileSha256: Value(fileSha256),
      importedAt: Value(importedAt),
      periodStart: periodStart == null && nullToAbsent
          ? const Value.absent()
          : Value(periodStart),
      periodEnd: periodEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(periodEnd),
      rowCount: Value(rowCount),
      createdCount: Value(createdCount),
      duplicateCount: Value(duplicateCount),
      matchedCount: Value(matchedCount),
      leftOutCount: Value(leftOutCount),
      createdAccountCount: Value(createdAccountCount),
      createdCategoryCount: Value(createdCategoryCount),
      coverageBp: coverageBp == null && nullToAbsent
          ? const Value.absent()
          : Value(coverageBp),
    );
  }

  factory ImportBatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportBatchRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      profileId: serializer.fromJson<String?>(json['profileId']),
      kind: serializer.fromJson<ImportKind>(json['kind']),
      accountId: serializer.fromJson<String?>(json['accountId']),
      fileName: serializer.fromJson<String>(json['fileName']),
      fileSha256: serializer.fromJson<String>(json['fileSha256']),
      importedAt: serializer.fromJson<DateTime>(json['importedAt']),
      periodStart: serializer.fromJson<Day?>(json['periodStart']),
      periodEnd: serializer.fromJson<Day?>(json['periodEnd']),
      rowCount: serializer.fromJson<int>(json['rowCount']),
      createdCount: serializer.fromJson<int>(json['createdCount']),
      duplicateCount: serializer.fromJson<int>(json['duplicateCount']),
      matchedCount: serializer.fromJson<int>(json['matchedCount']),
      leftOutCount: serializer.fromJson<int>(json['leftOutCount']),
      createdAccountCount: serializer.fromJson<int>(
        json['createdAccountCount'],
      ),
      createdCategoryCount: serializer.fromJson<int>(
        json['createdCategoryCount'],
      ),
      coverageBp: serializer.fromJson<int?>(json['coverageBp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'profileId': serializer.toJson<String?>(profileId),
      'kind': serializer.toJson<ImportKind>(kind),
      'accountId': serializer.toJson<String?>(accountId),
      'fileName': serializer.toJson<String>(fileName),
      'fileSha256': serializer.toJson<String>(fileSha256),
      'importedAt': serializer.toJson<DateTime>(importedAt),
      'periodStart': serializer.toJson<Day?>(periodStart),
      'periodEnd': serializer.toJson<Day?>(periodEnd),
      'rowCount': serializer.toJson<int>(rowCount),
      'createdCount': serializer.toJson<int>(createdCount),
      'duplicateCount': serializer.toJson<int>(duplicateCount),
      'matchedCount': serializer.toJson<int>(matchedCount),
      'leftOutCount': serializer.toJson<int>(leftOutCount),
      'createdAccountCount': serializer.toJson<int>(createdAccountCount),
      'createdCategoryCount': serializer.toJson<int>(createdCategoryCount),
      'coverageBp': serializer.toJson<int?>(coverageBp),
    };
  }

  ImportBatchRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<String?> profileId = const Value.absent(),
    ImportKind? kind,
    Value<String?> accountId = const Value.absent(),
    String? fileName,
    String? fileSha256,
    DateTime? importedAt,
    Value<Day?> periodStart = const Value.absent(),
    Value<Day?> periodEnd = const Value.absent(),
    int? rowCount,
    int? createdCount,
    int? duplicateCount,
    int? matchedCount,
    int? leftOutCount,
    int? createdAccountCount,
    int? createdCategoryCount,
    Value<int?> coverageBp = const Value.absent(),
  }) => ImportBatchRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    profileId: profileId.present ? profileId.value : this.profileId,
    kind: kind ?? this.kind,
    accountId: accountId.present ? accountId.value : this.accountId,
    fileName: fileName ?? this.fileName,
    fileSha256: fileSha256 ?? this.fileSha256,
    importedAt: importedAt ?? this.importedAt,
    periodStart: periodStart.present ? periodStart.value : this.periodStart,
    periodEnd: periodEnd.present ? periodEnd.value : this.periodEnd,
    rowCount: rowCount ?? this.rowCount,
    createdCount: createdCount ?? this.createdCount,
    duplicateCount: duplicateCount ?? this.duplicateCount,
    matchedCount: matchedCount ?? this.matchedCount,
    leftOutCount: leftOutCount ?? this.leftOutCount,
    createdAccountCount: createdAccountCount ?? this.createdAccountCount,
    createdCategoryCount: createdCategoryCount ?? this.createdCategoryCount,
    coverageBp: coverageBp.present ? coverageBp.value : this.coverageBp,
  );
  ImportBatchRow copyWithCompanion(ImportBatchTableCompanion data) {
    return ImportBatchRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      kind: data.kind.present ? data.kind.value : this.kind,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      fileSha256: data.fileSha256.present
          ? data.fileSha256.value
          : this.fileSha256,
      importedAt: data.importedAt.present
          ? data.importedAt.value
          : this.importedAt,
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      periodEnd: data.periodEnd.present ? data.periodEnd.value : this.periodEnd,
      rowCount: data.rowCount.present ? data.rowCount.value : this.rowCount,
      createdCount: data.createdCount.present
          ? data.createdCount.value
          : this.createdCount,
      duplicateCount: data.duplicateCount.present
          ? data.duplicateCount.value
          : this.duplicateCount,
      matchedCount: data.matchedCount.present
          ? data.matchedCount.value
          : this.matchedCount,
      leftOutCount: data.leftOutCount.present
          ? data.leftOutCount.value
          : this.leftOutCount,
      createdAccountCount: data.createdAccountCount.present
          ? data.createdAccountCount.value
          : this.createdAccountCount,
      createdCategoryCount: data.createdCategoryCount.present
          ? data.createdCategoryCount.value
          : this.createdCategoryCount,
      coverageBp: data.coverageBp.present
          ? data.coverageBp.value
          : this.coverageBp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatchRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('profileId: $profileId, ')
          ..write('kind: $kind, ')
          ..write('accountId: $accountId, ')
          ..write('fileName: $fileName, ')
          ..write('fileSha256: $fileSha256, ')
          ..write('importedAt: $importedAt, ')
          ..write('periodStart: $periodStart, ')
          ..write('periodEnd: $periodEnd, ')
          ..write('rowCount: $rowCount, ')
          ..write('createdCount: $createdCount, ')
          ..write('duplicateCount: $duplicateCount, ')
          ..write('matchedCount: $matchedCount, ')
          ..write('leftOutCount: $leftOutCount, ')
          ..write('createdAccountCount: $createdAccountCount, ')
          ..write('createdCategoryCount: $createdCategoryCount, ')
          ..write('coverageBp: $coverageBp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    profileId,
    kind,
    accountId,
    fileName,
    fileSha256,
    importedAt,
    periodStart,
    periodEnd,
    rowCount,
    createdCount,
    duplicateCount,
    matchedCount,
    leftOutCount,
    createdAccountCount,
    createdCategoryCount,
    coverageBp,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportBatchRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.profileId == this.profileId &&
          other.kind == this.kind &&
          other.accountId == this.accountId &&
          other.fileName == this.fileName &&
          other.fileSha256 == this.fileSha256 &&
          other.importedAt == this.importedAt &&
          other.periodStart == this.periodStart &&
          other.periodEnd == this.periodEnd &&
          other.rowCount == this.rowCount &&
          other.createdCount == this.createdCount &&
          other.duplicateCount == this.duplicateCount &&
          other.matchedCount == this.matchedCount &&
          other.leftOutCount == this.leftOutCount &&
          other.createdAccountCount == this.createdAccountCount &&
          other.createdCategoryCount == this.createdCategoryCount &&
          other.coverageBp == this.coverageBp);
}

class ImportBatchTableCompanion extends UpdateCompanion<ImportBatchRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String?> profileId;
  final Value<ImportKind> kind;
  final Value<String?> accountId;
  final Value<String> fileName;
  final Value<String> fileSha256;
  final Value<DateTime> importedAt;
  final Value<Day?> periodStart;
  final Value<Day?> periodEnd;
  final Value<int> rowCount;
  final Value<int> createdCount;
  final Value<int> duplicateCount;
  final Value<int> matchedCount;
  final Value<int> leftOutCount;
  final Value<int> createdAccountCount;
  final Value<int> createdCategoryCount;
  final Value<int?> coverageBp;
  final Value<int> rowid;
  const ImportBatchTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.profileId = const Value.absent(),
    this.kind = const Value.absent(),
    this.accountId = const Value.absent(),
    this.fileName = const Value.absent(),
    this.fileSha256 = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.periodEnd = const Value.absent(),
    this.rowCount = const Value.absent(),
    this.createdCount = const Value.absent(),
    this.duplicateCount = const Value.absent(),
    this.matchedCount = const Value.absent(),
    this.leftOutCount = const Value.absent(),
    this.createdAccountCount = const Value.absent(),
    this.createdCategoryCount = const Value.absent(),
    this.coverageBp = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportBatchTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.profileId = const Value.absent(),
    required ImportKind kind,
    this.accountId = const Value.absent(),
    required String fileName,
    required String fileSha256,
    required DateTime importedAt,
    this.periodStart = const Value.absent(),
    this.periodEnd = const Value.absent(),
    required int rowCount,
    required int createdCount,
    required int duplicateCount,
    required int matchedCount,
    required int leftOutCount,
    required int createdAccountCount,
    required int createdCategoryCount,
    this.coverageBp = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       kind = Value(kind),
       fileName = Value(fileName),
       fileSha256 = Value(fileSha256),
       importedAt = Value(importedAt),
       rowCount = Value(rowCount),
       createdCount = Value(createdCount),
       duplicateCount = Value(duplicateCount),
       matchedCount = Value(matchedCount),
       leftOutCount = Value(leftOutCount),
       createdAccountCount = Value(createdAccountCount),
       createdCategoryCount = Value(createdCategoryCount);
  static Insertable<ImportBatchRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? profileId,
    Expression<String>? kind,
    Expression<String>? accountId,
    Expression<String>? fileName,
    Expression<String>? fileSha256,
    Expression<int>? importedAt,
    Expression<String>? periodStart,
    Expression<String>? periodEnd,
    Expression<int>? rowCount,
    Expression<int>? createdCount,
    Expression<int>? duplicateCount,
    Expression<int>? matchedCount,
    Expression<int>? leftOutCount,
    Expression<int>? createdAccountCount,
    Expression<int>? createdCategoryCount,
    Expression<int>? coverageBp,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (profileId != null) 'profile_id': profileId,
      if (kind != null) 'kind': kind,
      if (accountId != null) 'account_id': accountId,
      if (fileName != null) 'file_name': fileName,
      if (fileSha256 != null) 'file_sha256': fileSha256,
      if (importedAt != null) 'imported_at': importedAt,
      if (periodStart != null) 'period_start': periodStart,
      if (periodEnd != null) 'period_end': periodEnd,
      if (rowCount != null) 'row_count': rowCount,
      if (createdCount != null) 'created_count': createdCount,
      if (duplicateCount != null) 'duplicate_count': duplicateCount,
      if (matchedCount != null) 'matched_count': matchedCount,
      if (leftOutCount != null) 'left_out_count': leftOutCount,
      if (createdAccountCount != null)
        'created_account_count': createdAccountCount,
      if (createdCategoryCount != null)
        'created_category_count': createdCategoryCount,
      if (coverageBp != null) 'coverage_bp': coverageBp,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportBatchTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String?>? profileId,
    Value<ImportKind>? kind,
    Value<String?>? accountId,
    Value<String>? fileName,
    Value<String>? fileSha256,
    Value<DateTime>? importedAt,
    Value<Day?>? periodStart,
    Value<Day?>? periodEnd,
    Value<int>? rowCount,
    Value<int>? createdCount,
    Value<int>? duplicateCount,
    Value<int>? matchedCount,
    Value<int>? leftOutCount,
    Value<int>? createdAccountCount,
    Value<int>? createdCategoryCount,
    Value<int?>? coverageBp,
    Value<int>? rowid,
  }) {
    return ImportBatchTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      profileId: profileId ?? this.profileId,
      kind: kind ?? this.kind,
      accountId: accountId ?? this.accountId,
      fileName: fileName ?? this.fileName,
      fileSha256: fileSha256 ?? this.fileSha256,
      importedAt: importedAt ?? this.importedAt,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      rowCount: rowCount ?? this.rowCount,
      createdCount: createdCount ?? this.createdCount,
      duplicateCount: duplicateCount ?? this.duplicateCount,
      matchedCount: matchedCount ?? this.matchedCount,
      leftOutCount: leftOutCount ?? this.leftOutCount,
      createdAccountCount: createdAccountCount ?? this.createdAccountCount,
      createdCategoryCount: createdCategoryCount ?? this.createdCategoryCount,
      coverageBp: coverageBp ?? this.coverageBp,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ImportBatchTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ImportBatchTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $ImportBatchTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $ImportBatchTableTable.$converterkind.toSql(kind.value),
      );
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (fileSha256.present) {
      map['file_sha256'] = Variable<String>(fileSha256.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<int>(
        $ImportBatchTableTable.$converterimportedAt.toSql(importedAt.value),
      );
    }
    if (periodStart.present) {
      map['period_start'] = Variable<String>(
        $ImportBatchTableTable.$converterperiodStartn.toSql(periodStart.value),
      );
    }
    if (periodEnd.present) {
      map['period_end'] = Variable<String>(
        $ImportBatchTableTable.$converterperiodEndn.toSql(periodEnd.value),
      );
    }
    if (rowCount.present) {
      map['row_count'] = Variable<int>(rowCount.value);
    }
    if (createdCount.present) {
      map['created_count'] = Variable<int>(createdCount.value);
    }
    if (duplicateCount.present) {
      map['duplicate_count'] = Variable<int>(duplicateCount.value);
    }
    if (matchedCount.present) {
      map['matched_count'] = Variable<int>(matchedCount.value);
    }
    if (leftOutCount.present) {
      map['left_out_count'] = Variable<int>(leftOutCount.value);
    }
    if (createdAccountCount.present) {
      map['created_account_count'] = Variable<int>(createdAccountCount.value);
    }
    if (createdCategoryCount.present) {
      map['created_category_count'] = Variable<int>(createdCategoryCount.value);
    }
    if (coverageBp.present) {
      map['coverage_bp'] = Variable<int>(coverageBp.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportBatchTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('profileId: $profileId, ')
          ..write('kind: $kind, ')
          ..write('accountId: $accountId, ')
          ..write('fileName: $fileName, ')
          ..write('fileSha256: $fileSha256, ')
          ..write('importedAt: $importedAt, ')
          ..write('periodStart: $periodStart, ')
          ..write('periodEnd: $periodEnd, ')
          ..write('rowCount: $rowCount, ')
          ..write('createdCount: $createdCount, ')
          ..write('duplicateCount: $duplicateCount, ')
          ..write('matchedCount: $matchedCount, ')
          ..write('leftOutCount: $leftOutCount, ')
          ..write('createdAccountCount: $createdAccountCount, ')
          ..write('createdCategoryCount: $createdCategoryCount, ')
          ..write('coverageBp: $coverageBp, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ImportMergeTableTable extends ImportMergeTable
    with TableInfo<$ImportMergeTableTable, ImportMergeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImportMergeTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImportMergeTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImportMergeTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($ImportMergeTableTable.$converterdeletedAtn);
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  @override
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES import_batch (id)',
    ),
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _previousIdMeta = const VerificationMeta(
    'previousId',
  );
  @override
  late final GeneratedColumn<String> previousId = GeneratedColumn<String>(
    'previous_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES import_merge (id)',
    ),
  );
  static const VerificationMeta _formerMeta = const VerificationMeta('former');
  @override
  late final GeneratedColumn<String> former = GeneratedColumn<String>(
    'former',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _writtenMeta = const VerificationMeta(
    'written',
  );
  @override
  late final GeneratedColumn<String> written = GeneratedColumn<String>(
    'written',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    batchId,
    transactionId,
    previousId,
    former,
    written,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'import_merge';
  @override
  VerificationContext validateIntegrity(
    Insertable<ImportMergeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    if (data.containsKey('previous_id')) {
      context.handle(
        _previousIdMeta,
        previousId.isAcceptableOrUnknown(data['previous_id']!, _previousIdMeta),
      );
    }
    if (data.containsKey('former')) {
      context.handle(
        _formerMeta,
        former.isAcceptableOrUnknown(data['former']!, _formerMeta),
      );
    } else if (isInserting) {
      context.missing(_formerMeta);
    }
    if (data.containsKey('written')) {
      context.handle(
        _writtenMeta,
        written.isAcceptableOrUnknown(data['written']!, _writtenMeta),
      );
    } else if (isInserting) {
      context.missing(_writtenMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ImportMergeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ImportMergeRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $ImportMergeTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $ImportMergeTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $ImportMergeTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      ),
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
      previousId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}previous_id'],
      ),
      former: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}former'],
      )!,
      written: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}written'],
      )!,
    );
  }

  @override
  $ImportMergeTableTable createAlias(String alias) {
    return $ImportMergeTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class ImportMergeRow extends DataClass implements Insertable<ImportMergeRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Null when the user made the transfer, of two that were there.
  final String? batchId;
  final String transactionId;

  /// The merge that had completed the same transaction before this one.
  final String? previousId;
  final String former;
  final String written;
  const ImportMergeRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    this.batchId,
    required this.transactionId,
    this.previousId,
    required this.former,
    required this.written,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $ImportMergeTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $ImportMergeTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $ImportMergeTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    if (!nullToAbsent || batchId != null) {
      map['batch_id'] = Variable<String>(batchId);
    }
    map['transaction_id'] = Variable<String>(transactionId);
    if (!nullToAbsent || previousId != null) {
      map['previous_id'] = Variable<String>(previousId);
    }
    map['former'] = Variable<String>(former);
    map['written'] = Variable<String>(written);
    return map;
  }

  ImportMergeTableCompanion toCompanion(bool nullToAbsent) {
    return ImportMergeTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      batchId: batchId == null && nullToAbsent
          ? const Value.absent()
          : Value(batchId),
      transactionId: Value(transactionId),
      previousId: previousId == null && nullToAbsent
          ? const Value.absent()
          : Value(previousId),
      former: Value(former),
      written: Value(written),
    );
  }

  factory ImportMergeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ImportMergeRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      batchId: serializer.fromJson<String?>(json['batchId']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
      previousId: serializer.fromJson<String?>(json['previousId']),
      former: serializer.fromJson<String>(json['former']),
      written: serializer.fromJson<String>(json['written']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'batchId': serializer.toJson<String?>(batchId),
      'transactionId': serializer.toJson<String>(transactionId),
      'previousId': serializer.toJson<String?>(previousId),
      'former': serializer.toJson<String>(former),
      'written': serializer.toJson<String>(written),
    };
  }

  ImportMergeRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    Value<String?> batchId = const Value.absent(),
    String? transactionId,
    Value<String?> previousId = const Value.absent(),
    String? former,
    String? written,
  }) => ImportMergeRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    batchId: batchId.present ? batchId.value : this.batchId,
    transactionId: transactionId ?? this.transactionId,
    previousId: previousId.present ? previousId.value : this.previousId,
    former: former ?? this.former,
    written: written ?? this.written,
  );
  ImportMergeRow copyWithCompanion(ImportMergeTableCompanion data) {
    return ImportMergeRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
      previousId: data.previousId.present
          ? data.previousId.value
          : this.previousId,
      former: data.former.present ? data.former.value : this.former,
      written: data.written.present ? data.written.value : this.written,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ImportMergeRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('batchId: $batchId, ')
          ..write('transactionId: $transactionId, ')
          ..write('previousId: $previousId, ')
          ..write('former: $former, ')
          ..write('written: $written')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    batchId,
    transactionId,
    previousId,
    former,
    written,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImportMergeRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.batchId == this.batchId &&
          other.transactionId == this.transactionId &&
          other.previousId == this.previousId &&
          other.former == this.former &&
          other.written == this.written);
}

class ImportMergeTableCompanion extends UpdateCompanion<ImportMergeRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String?> batchId;
  final Value<String> transactionId;
  final Value<String?> previousId;
  final Value<String> former;
  final Value<String> written;
  final Value<int> rowid;
  const ImportMergeTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.batchId = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.previousId = const Value.absent(),
    this.former = const Value.absent(),
    this.written = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImportMergeTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.batchId = const Value.absent(),
    required String transactionId,
    this.previousId = const Value.absent(),
    required String former,
    required String written,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       transactionId = Value(transactionId),
       former = Value(former),
       written = Value(written);
  static Insertable<ImportMergeRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? batchId,
    Expression<String>? transactionId,
    Expression<String>? previousId,
    Expression<String>? former,
    Expression<String>? written,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (batchId != null) 'batch_id': batchId,
      if (transactionId != null) 'transaction_id': transactionId,
      if (previousId != null) 'previous_id': previousId,
      if (former != null) 'former': former,
      if (written != null) 'written': written,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImportMergeTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String?>? batchId,
    Value<String>? transactionId,
    Value<String?>? previousId,
    Value<String>? former,
    Value<String>? written,
    Value<int>? rowid,
  }) {
    return ImportMergeTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      batchId: batchId ?? this.batchId,
      transactionId: transactionId ?? this.transactionId,
      previousId: previousId ?? this.previousId,
      former: former ?? this.former,
      written: written ?? this.written,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $ImportMergeTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $ImportMergeTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $ImportMergeTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (previousId.present) {
      map['previous_id'] = Variable<String>(previousId.value);
    }
    if (former.present) {
      map['former'] = Variable<String>(former.value);
    }
    if (written.present) {
      map['written'] = Variable<String>(written.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImportMergeTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('batchId: $batchId, ')
          ..write('transactionId: $transactionId, ')
          ..write('previousId: $previousId, ')
          ..write('former: $former, ')
          ..write('written: $written, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeriesTableTable extends SeriesTable
    with TableInfo<$SeriesTableTable, SeriesRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeriesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SeriesTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SeriesTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SeriesTableTable.$converterdeletedAtn);
  @override
  late final GeneratedColumnWithTypeConverter<SeriesKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        check: () =>
            kind.isIn(const ['bill', 'subscription', 'income', 'transfer']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SeriesKind>($SeriesTableTable.$converterkind);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES category (id)',
    ),
  );
  static const VerificationMeta _isAutopayMeta = const VerificationMeta(
    'isAutopay',
  );
  @override
  late final GeneratedColumn<bool> isAutopay = GeneratedColumn<bool>(
    'is_autopay',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_autopay" IN (0, 1))',
    ),
  );
  static const VerificationMeta _noticePeriodDaysMeta = const VerificationMeta(
    'noticePeriodDays',
  );
  @override
  late final GeneratedColumn<int> noticePeriodDays = GeneratedColumn<int>(
    'notice_period_days',
    aliasedName,
    true,
    check: () => ComparableExpr(noticePeriodDays).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> commitmentEndsOn =
      GeneratedColumn<String>(
        'commitment_ends_on',
        aliasedName,
        true,
        check: () => isDay(commitmentEndsOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($SeriesTableTable.$convertercommitmentEndsOnn);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> plannedEndOn =
      GeneratedColumn<String>(
        'planned_end_on',
        aliasedName,
        true,
        check: () => isDay(plannedEndOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($SeriesTableTable.$converterplannedEndOnn);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> endedOn =
      GeneratedColumn<String>(
        'ended_on',
        aliasedName,
        true,
        check: () => isDay(endedOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($SeriesTableTable.$converterendedOnn);
  static const VerificationMeta _isReminderOnMeta = const VerificationMeta(
    'isReminderOn',
  );
  @override
  late final GeneratedColumn<bool> isReminderOn = GeneratedColumn<bool>(
    'is_reminder_on',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_reminder_on" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _reminderLeadDaysMeta = const VerificationMeta(
    'reminderLeadDays',
  );
  @override
  late final GeneratedColumn<int> reminderLeadDays = GeneratedColumn<int>(
    'reminder_lead_days',
    aliasedName,
    false,
    check: () => ComparableExpr(reminderLeadDays).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(3),
  );
  static const VerificationMeta _isIncomeGuaranteedMeta =
      const VerificationMeta('isIncomeGuaranteed');
  @override
  late final GeneratedColumn<bool> isIncomeGuaranteed = GeneratedColumn<bool>(
    'is_income_guaranteed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_income_guaranteed" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isEstimateCountedMeta = const VerificationMeta(
    'isEstimateCounted',
  );
  @override
  late final GeneratedColumn<bool> isEstimateCounted = GeneratedColumn<bool>(
    'is_estimate_counted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_estimate_counted" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _isUseAskedMeta = const VerificationMeta(
    'isUseAsked',
  );
  @override
  late final GeneratedColumn<bool> isUseAsked = GeneratedColumn<bool>(
    'is_use_asked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_use_asked" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> askedFrom =
      GeneratedColumn<String>(
        'asked_from',
        aliasedName,
        true,
        check: () => isDay(askedFrom),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($SeriesTableTable.$converteraskedFromn);
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    kind,
    name,
    categoryId,
    isAutopay,
    noticePeriodDays,
    commitmentEndsOn,
    plannedEndOn,
    endedOn,
    isReminderOn,
    reminderLeadDays,
    isIncomeGuaranteed,
    isEstimateCounted,
    isUseAsked,
    askedFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'series';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeriesRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('is_autopay')) {
      context.handle(
        _isAutopayMeta,
        isAutopay.isAcceptableOrUnknown(data['is_autopay']!, _isAutopayMeta),
      );
    } else if (isInserting) {
      context.missing(_isAutopayMeta);
    }
    if (data.containsKey('notice_period_days')) {
      context.handle(
        _noticePeriodDaysMeta,
        noticePeriodDays.isAcceptableOrUnknown(
          data['notice_period_days']!,
          _noticePeriodDaysMeta,
        ),
      );
    }
    if (data.containsKey('is_reminder_on')) {
      context.handle(
        _isReminderOnMeta,
        isReminderOn.isAcceptableOrUnknown(
          data['is_reminder_on']!,
          _isReminderOnMeta,
        ),
      );
    }
    if (data.containsKey('reminder_lead_days')) {
      context.handle(
        _reminderLeadDaysMeta,
        reminderLeadDays.isAcceptableOrUnknown(
          data['reminder_lead_days']!,
          _reminderLeadDaysMeta,
        ),
      );
    }
    if (data.containsKey('is_income_guaranteed')) {
      context.handle(
        _isIncomeGuaranteedMeta,
        isIncomeGuaranteed.isAcceptableOrUnknown(
          data['is_income_guaranteed']!,
          _isIncomeGuaranteedMeta,
        ),
      );
    }
    if (data.containsKey('is_estimate_counted')) {
      context.handle(
        _isEstimateCountedMeta,
        isEstimateCounted.isAcceptableOrUnknown(
          data['is_estimate_counted']!,
          _isEstimateCountedMeta,
        ),
      );
    }
    if (data.containsKey('is_use_asked')) {
      context.handle(
        _isUseAskedMeta,
        isUseAsked.isAcceptableOrUnknown(
          data['is_use_asked']!,
          _isUseAskedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SeriesRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeriesRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $SeriesTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SeriesTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $SeriesTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      kind: $SeriesTableTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      isAutopay: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_autopay'],
      )!,
      noticePeriodDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notice_period_days'],
      ),
      commitmentEndsOn: $SeriesTableTable.$convertercommitmentEndsOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}commitment_ends_on'],
        ),
      ),
      plannedEndOn: $SeriesTableTable.$converterplannedEndOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}planned_end_on'],
        ),
      ),
      endedOn: $SeriesTableTable.$converterendedOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}ended_on'],
        ),
      ),
      isReminderOn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_reminder_on'],
      )!,
      reminderLeadDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_lead_days'],
      )!,
      isIncomeGuaranteed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_income_guaranteed'],
      )!,
      isEstimateCounted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_estimate_counted'],
      )!,
      isUseAsked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_use_asked'],
      )!,
      askedFrom: $SeriesTableTable.$converteraskedFromn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}asked_from'],
        ),
      ),
    );
  }

  @override
  $SeriesTableTable createAlias(String alias) {
    return $SeriesTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<SeriesKind, String> $converterkind = const EnumConverter(
    SeriesKind.values,
  );
  static TypeConverter<Day, String> $convertercommitmentEndsOn =
      const DayConverter();
  static TypeConverter<Day?, String?> $convertercommitmentEndsOnn =
      NullAwareTypeConverter.wrap($convertercommitmentEndsOn);
  static TypeConverter<Day, String> $converterplannedEndOn =
      const DayConverter();
  static TypeConverter<Day?, String?> $converterplannedEndOnn =
      NullAwareTypeConverter.wrap($converterplannedEndOn);
  static TypeConverter<Day, String> $converterendedOn = const DayConverter();
  static TypeConverter<Day?, String?> $converterendedOnn =
      NullAwareTypeConverter.wrap($converterendedOn);
  static TypeConverter<Day, String> $converteraskedFrom = const DayConverter();
  static TypeConverter<Day?, String?> $converteraskedFromn =
      NullAwareTypeConverter.wrap($converteraskedFrom);
  @override
  bool get isStrict => true;
}

class SeriesRow extends DataClass implements Insertable<SeriesRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final SeriesKind kind;

  /// Null for the name of the payee, or of the account it goes to.
  final String? name;
  final String? categoryId;
  final bool isAutopay;
  final int? noticePeriodDays;
  final Day? commitmentEndsOn;
  final Day? plannedEndOn;
  final Day? endedOn;

  /// Whether its dates are announced, and how long before when the user pays by
  /// hand. The defaults are for the ledgers that had neither.
  final bool isReminderOn;
  final int reminderLeadDays;

  /// Whether the user counts on an income. The default is for the ledgers that
  /// did not ask.
  final bool isIncomeGuaranteed;

  /// Whether the balance counts the usual amount from its day on, until the
  /// user tells the real one (`ENG-035`).
  final bool isEstimateCounted;

  /// Whether the app asks once a month how much a subscription is used
  /// (`WTH-002`).
  final bool isUseAsked;

  /// No amount is asked for before this day. Null when it is not known: then
  /// none is.
  final Day? askedFrom;
  const SeriesRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.kind,
    this.name,
    this.categoryId,
    required this.isAutopay,
    this.noticePeriodDays,
    this.commitmentEndsOn,
    this.plannedEndOn,
    this.endedOn,
    required this.isReminderOn,
    required this.reminderLeadDays,
    required this.isIncomeGuaranteed,
    required this.isEstimateCounted,
    required this.isUseAsked,
    this.askedFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $SeriesTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SeriesTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $SeriesTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    {
      map['kind'] = Variable<String>(
        $SeriesTableTable.$converterkind.toSql(kind),
      );
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['is_autopay'] = Variable<bool>(isAutopay);
    if (!nullToAbsent || noticePeriodDays != null) {
      map['notice_period_days'] = Variable<int>(noticePeriodDays);
    }
    if (!nullToAbsent || commitmentEndsOn != null) {
      map['commitment_ends_on'] = Variable<String>(
        $SeriesTableTable.$convertercommitmentEndsOnn.toSql(commitmentEndsOn),
      );
    }
    if (!nullToAbsent || plannedEndOn != null) {
      map['planned_end_on'] = Variable<String>(
        $SeriesTableTable.$converterplannedEndOnn.toSql(plannedEndOn),
      );
    }
    if (!nullToAbsent || endedOn != null) {
      map['ended_on'] = Variable<String>(
        $SeriesTableTable.$converterendedOnn.toSql(endedOn),
      );
    }
    map['is_reminder_on'] = Variable<bool>(isReminderOn);
    map['reminder_lead_days'] = Variable<int>(reminderLeadDays);
    map['is_income_guaranteed'] = Variable<bool>(isIncomeGuaranteed);
    map['is_estimate_counted'] = Variable<bool>(isEstimateCounted);
    map['is_use_asked'] = Variable<bool>(isUseAsked);
    if (!nullToAbsent || askedFrom != null) {
      map['asked_from'] = Variable<String>(
        $SeriesTableTable.$converteraskedFromn.toSql(askedFrom),
      );
    }
    return map;
  }

  SeriesTableCompanion toCompanion(bool nullToAbsent) {
    return SeriesTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      kind: Value(kind),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      isAutopay: Value(isAutopay),
      noticePeriodDays: noticePeriodDays == null && nullToAbsent
          ? const Value.absent()
          : Value(noticePeriodDays),
      commitmentEndsOn: commitmentEndsOn == null && nullToAbsent
          ? const Value.absent()
          : Value(commitmentEndsOn),
      plannedEndOn: plannedEndOn == null && nullToAbsent
          ? const Value.absent()
          : Value(plannedEndOn),
      endedOn: endedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(endedOn),
      isReminderOn: Value(isReminderOn),
      reminderLeadDays: Value(reminderLeadDays),
      isIncomeGuaranteed: Value(isIncomeGuaranteed),
      isEstimateCounted: Value(isEstimateCounted),
      isUseAsked: Value(isUseAsked),
      askedFrom: askedFrom == null && nullToAbsent
          ? const Value.absent()
          : Value(askedFrom),
    );
  }

  factory SeriesRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeriesRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      kind: serializer.fromJson<SeriesKind>(json['kind']),
      name: serializer.fromJson<String?>(json['name']),
      categoryId: serializer.fromJson<String?>(json['categoryId']),
      isAutopay: serializer.fromJson<bool>(json['isAutopay']),
      noticePeriodDays: serializer.fromJson<int?>(json['noticePeriodDays']),
      commitmentEndsOn: serializer.fromJson<Day?>(json['commitmentEndsOn']),
      plannedEndOn: serializer.fromJson<Day?>(json['plannedEndOn']),
      endedOn: serializer.fromJson<Day?>(json['endedOn']),
      isReminderOn: serializer.fromJson<bool>(json['isReminderOn']),
      reminderLeadDays: serializer.fromJson<int>(json['reminderLeadDays']),
      isIncomeGuaranteed: serializer.fromJson<bool>(json['isIncomeGuaranteed']),
      isEstimateCounted: serializer.fromJson<bool>(json['isEstimateCounted']),
      isUseAsked: serializer.fromJson<bool>(json['isUseAsked']),
      askedFrom: serializer.fromJson<Day?>(json['askedFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'kind': serializer.toJson<SeriesKind>(kind),
      'name': serializer.toJson<String?>(name),
      'categoryId': serializer.toJson<String?>(categoryId),
      'isAutopay': serializer.toJson<bool>(isAutopay),
      'noticePeriodDays': serializer.toJson<int?>(noticePeriodDays),
      'commitmentEndsOn': serializer.toJson<Day?>(commitmentEndsOn),
      'plannedEndOn': serializer.toJson<Day?>(plannedEndOn),
      'endedOn': serializer.toJson<Day?>(endedOn),
      'isReminderOn': serializer.toJson<bool>(isReminderOn),
      'reminderLeadDays': serializer.toJson<int>(reminderLeadDays),
      'isIncomeGuaranteed': serializer.toJson<bool>(isIncomeGuaranteed),
      'isEstimateCounted': serializer.toJson<bool>(isEstimateCounted),
      'isUseAsked': serializer.toJson<bool>(isUseAsked),
      'askedFrom': serializer.toJson<Day?>(askedFrom),
    };
  }

  SeriesRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    SeriesKind? kind,
    Value<String?> name = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    bool? isAutopay,
    Value<int?> noticePeriodDays = const Value.absent(),
    Value<Day?> commitmentEndsOn = const Value.absent(),
    Value<Day?> plannedEndOn = const Value.absent(),
    Value<Day?> endedOn = const Value.absent(),
    bool? isReminderOn,
    int? reminderLeadDays,
    bool? isIncomeGuaranteed,
    bool? isEstimateCounted,
    bool? isUseAsked,
    Value<Day?> askedFrom = const Value.absent(),
  }) => SeriesRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    kind: kind ?? this.kind,
    name: name.present ? name.value : this.name,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    isAutopay: isAutopay ?? this.isAutopay,
    noticePeriodDays: noticePeriodDays.present
        ? noticePeriodDays.value
        : this.noticePeriodDays,
    commitmentEndsOn: commitmentEndsOn.present
        ? commitmentEndsOn.value
        : this.commitmentEndsOn,
    plannedEndOn: plannedEndOn.present ? plannedEndOn.value : this.plannedEndOn,
    endedOn: endedOn.present ? endedOn.value : this.endedOn,
    isReminderOn: isReminderOn ?? this.isReminderOn,
    reminderLeadDays: reminderLeadDays ?? this.reminderLeadDays,
    isIncomeGuaranteed: isIncomeGuaranteed ?? this.isIncomeGuaranteed,
    isEstimateCounted: isEstimateCounted ?? this.isEstimateCounted,
    isUseAsked: isUseAsked ?? this.isUseAsked,
    askedFrom: askedFrom.present ? askedFrom.value : this.askedFrom,
  );
  SeriesRow copyWithCompanion(SeriesTableCompanion data) {
    return SeriesRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      isAutopay: data.isAutopay.present ? data.isAutopay.value : this.isAutopay,
      noticePeriodDays: data.noticePeriodDays.present
          ? data.noticePeriodDays.value
          : this.noticePeriodDays,
      commitmentEndsOn: data.commitmentEndsOn.present
          ? data.commitmentEndsOn.value
          : this.commitmentEndsOn,
      plannedEndOn: data.plannedEndOn.present
          ? data.plannedEndOn.value
          : this.plannedEndOn,
      endedOn: data.endedOn.present ? data.endedOn.value : this.endedOn,
      isReminderOn: data.isReminderOn.present
          ? data.isReminderOn.value
          : this.isReminderOn,
      reminderLeadDays: data.reminderLeadDays.present
          ? data.reminderLeadDays.value
          : this.reminderLeadDays,
      isIncomeGuaranteed: data.isIncomeGuaranteed.present
          ? data.isIncomeGuaranteed.value
          : this.isIncomeGuaranteed,
      isEstimateCounted: data.isEstimateCounted.present
          ? data.isEstimateCounted.value
          : this.isEstimateCounted,
      isUseAsked: data.isUseAsked.present
          ? data.isUseAsked.value
          : this.isUseAsked,
      askedFrom: data.askedFrom.present ? data.askedFrom.value : this.askedFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeriesRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('isAutopay: $isAutopay, ')
          ..write('noticePeriodDays: $noticePeriodDays, ')
          ..write('commitmentEndsOn: $commitmentEndsOn, ')
          ..write('plannedEndOn: $plannedEndOn, ')
          ..write('endedOn: $endedOn, ')
          ..write('isReminderOn: $isReminderOn, ')
          ..write('reminderLeadDays: $reminderLeadDays, ')
          ..write('isIncomeGuaranteed: $isIncomeGuaranteed, ')
          ..write('isEstimateCounted: $isEstimateCounted, ')
          ..write('isUseAsked: $isUseAsked, ')
          ..write('askedFrom: $askedFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    kind,
    name,
    categoryId,
    isAutopay,
    noticePeriodDays,
    commitmentEndsOn,
    plannedEndOn,
    endedOn,
    isReminderOn,
    reminderLeadDays,
    isIncomeGuaranteed,
    isEstimateCounted,
    isUseAsked,
    askedFrom,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeriesRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.isAutopay == this.isAutopay &&
          other.noticePeriodDays == this.noticePeriodDays &&
          other.commitmentEndsOn == this.commitmentEndsOn &&
          other.plannedEndOn == this.plannedEndOn &&
          other.endedOn == this.endedOn &&
          other.isReminderOn == this.isReminderOn &&
          other.reminderLeadDays == this.reminderLeadDays &&
          other.isIncomeGuaranteed == this.isIncomeGuaranteed &&
          other.isEstimateCounted == this.isEstimateCounted &&
          other.isUseAsked == this.isUseAsked &&
          other.askedFrom == this.askedFrom);
}

class SeriesTableCompanion extends UpdateCompanion<SeriesRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<SeriesKind> kind;
  final Value<String?> name;
  final Value<String?> categoryId;
  final Value<bool> isAutopay;
  final Value<int?> noticePeriodDays;
  final Value<Day?> commitmentEndsOn;
  final Value<Day?> plannedEndOn;
  final Value<Day?> endedOn;
  final Value<bool> isReminderOn;
  final Value<int> reminderLeadDays;
  final Value<bool> isIncomeGuaranteed;
  final Value<bool> isEstimateCounted;
  final Value<bool> isUseAsked;
  final Value<Day?> askedFrom;
  final Value<int> rowid;
  const SeriesTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.isAutopay = const Value.absent(),
    this.noticePeriodDays = const Value.absent(),
    this.commitmentEndsOn = const Value.absent(),
    this.plannedEndOn = const Value.absent(),
    this.endedOn = const Value.absent(),
    this.isReminderOn = const Value.absent(),
    this.reminderLeadDays = const Value.absent(),
    this.isIncomeGuaranteed = const Value.absent(),
    this.isEstimateCounted = const Value.absent(),
    this.isUseAsked = const Value.absent(),
    this.askedFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeriesTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required SeriesKind kind,
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    required bool isAutopay,
    this.noticePeriodDays = const Value.absent(),
    this.commitmentEndsOn = const Value.absent(),
    this.plannedEndOn = const Value.absent(),
    this.endedOn = const Value.absent(),
    this.isReminderOn = const Value.absent(),
    this.reminderLeadDays = const Value.absent(),
    this.isIncomeGuaranteed = const Value.absent(),
    this.isEstimateCounted = const Value.absent(),
    this.isUseAsked = const Value.absent(),
    this.askedFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       kind = Value(kind),
       isAutopay = Value(isAutopay);
  static Insertable<SeriesRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? categoryId,
    Expression<bool>? isAutopay,
    Expression<int>? noticePeriodDays,
    Expression<String>? commitmentEndsOn,
    Expression<String>? plannedEndOn,
    Expression<String>? endedOn,
    Expression<bool>? isReminderOn,
    Expression<int>? reminderLeadDays,
    Expression<bool>? isIncomeGuaranteed,
    Expression<bool>? isEstimateCounted,
    Expression<bool>? isUseAsked,
    Expression<String>? askedFrom,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (isAutopay != null) 'is_autopay': isAutopay,
      if (noticePeriodDays != null) 'notice_period_days': noticePeriodDays,
      if (commitmentEndsOn != null) 'commitment_ends_on': commitmentEndsOn,
      if (plannedEndOn != null) 'planned_end_on': plannedEndOn,
      if (endedOn != null) 'ended_on': endedOn,
      if (isReminderOn != null) 'is_reminder_on': isReminderOn,
      if (reminderLeadDays != null) 'reminder_lead_days': reminderLeadDays,
      if (isIncomeGuaranteed != null)
        'is_income_guaranteed': isIncomeGuaranteed,
      if (isEstimateCounted != null) 'is_estimate_counted': isEstimateCounted,
      if (isUseAsked != null) 'is_use_asked': isUseAsked,
      if (askedFrom != null) 'asked_from': askedFrom,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeriesTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<SeriesKind>? kind,
    Value<String?>? name,
    Value<String?>? categoryId,
    Value<bool>? isAutopay,
    Value<int?>? noticePeriodDays,
    Value<Day?>? commitmentEndsOn,
    Value<Day?>? plannedEndOn,
    Value<Day?>? endedOn,
    Value<bool>? isReminderOn,
    Value<int>? reminderLeadDays,
    Value<bool>? isIncomeGuaranteed,
    Value<bool>? isEstimateCounted,
    Value<bool>? isUseAsked,
    Value<Day?>? askedFrom,
    Value<int>? rowid,
  }) {
    return SeriesTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      isAutopay: isAutopay ?? this.isAutopay,
      noticePeriodDays: noticePeriodDays ?? this.noticePeriodDays,
      commitmentEndsOn: commitmentEndsOn ?? this.commitmentEndsOn,
      plannedEndOn: plannedEndOn ?? this.plannedEndOn,
      endedOn: endedOn ?? this.endedOn,
      isReminderOn: isReminderOn ?? this.isReminderOn,
      reminderLeadDays: reminderLeadDays ?? this.reminderLeadDays,
      isIncomeGuaranteed: isIncomeGuaranteed ?? this.isIncomeGuaranteed,
      isEstimateCounted: isEstimateCounted ?? this.isEstimateCounted,
      isUseAsked: isUseAsked ?? this.isUseAsked,
      askedFrom: askedFrom ?? this.askedFrom,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SeriesTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SeriesTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $SeriesTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $SeriesTableTable.$converterkind.toSql(kind.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (isAutopay.present) {
      map['is_autopay'] = Variable<bool>(isAutopay.value);
    }
    if (noticePeriodDays.present) {
      map['notice_period_days'] = Variable<int>(noticePeriodDays.value);
    }
    if (commitmentEndsOn.present) {
      map['commitment_ends_on'] = Variable<String>(
        $SeriesTableTable.$convertercommitmentEndsOnn.toSql(
          commitmentEndsOn.value,
        ),
      );
    }
    if (plannedEndOn.present) {
      map['planned_end_on'] = Variable<String>(
        $SeriesTableTable.$converterplannedEndOnn.toSql(plannedEndOn.value),
      );
    }
    if (endedOn.present) {
      map['ended_on'] = Variable<String>(
        $SeriesTableTable.$converterendedOnn.toSql(endedOn.value),
      );
    }
    if (isReminderOn.present) {
      map['is_reminder_on'] = Variable<bool>(isReminderOn.value);
    }
    if (reminderLeadDays.present) {
      map['reminder_lead_days'] = Variable<int>(reminderLeadDays.value);
    }
    if (isIncomeGuaranteed.present) {
      map['is_income_guaranteed'] = Variable<bool>(isIncomeGuaranteed.value);
    }
    if (isEstimateCounted.present) {
      map['is_estimate_counted'] = Variable<bool>(isEstimateCounted.value);
    }
    if (isUseAsked.present) {
      map['is_use_asked'] = Variable<bool>(isUseAsked.value);
    }
    if (askedFrom.present) {
      map['asked_from'] = Variable<String>(
        $SeriesTableTable.$converteraskedFromn.toSql(askedFrom.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeriesTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('isAutopay: $isAutopay, ')
          ..write('noticePeriodDays: $noticePeriodDays, ')
          ..write('commitmentEndsOn: $commitmentEndsOn, ')
          ..write('plannedEndOn: $plannedEndOn, ')
          ..write('endedOn: $endedOn, ')
          ..write('isReminderOn: $isReminderOn, ')
          ..write('reminderLeadDays: $reminderLeadDays, ')
          ..write('isIncomeGuaranteed: $isIncomeGuaranteed, ')
          ..write('isEstimateCounted: $isEstimateCounted, ')
          ..write('isUseAsked: $isUseAsked, ')
          ..write('askedFrom: $askedFrom, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetTableTable extends BudgetTable
    with TableInfo<$BudgetTableTable, BudgetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BudgetTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BudgetTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($BudgetTableTable.$converterdeletedAtn);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BudgetMode, String> mode =
      GeneratedColumn<String>(
        'mode',
        aliasedName,
        false,
        check: () => mode.isIn(const ['limits', 'envelope']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BudgetMode>($BudgetTableTable.$convertermode);
  @override
  late final GeneratedColumnWithTypeConverter<BudgetPeriod, String> period =
      GeneratedColumn<String>(
        'period',
        aliasedName,
        false,
        check: () =>
            period.isIn(const ['monthly', 'weekly', 'pay_cycle', 'custom']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BudgetPeriod>($BudgetTableTable.$converterperiod);
  static const VerificationMeta _startDayMeta = const VerificationMeta(
    'startDay',
  );
  @override
  late final GeneratedColumn<int> startDay = GeneratedColumn<int>(
    'start_day',
    aliasedName,
    false,
    check: () => ComparableExpr(startDay).isBetweenValues(1, 28),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeJurisdictionMeta = const VerificationMeta(
    'scopeJurisdiction',
  );
  @override
  late final GeneratedColumn<String> scopeJurisdiction =
      GeneratedColumn<String>(
        'scope_jurisdiction',
        aliasedName,
        true,
        check: () => isCountryCode(scopeJurisdiction),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _planningRateMeta = const VerificationMeta(
    'planningRate',
  );
  @override
  late final GeneratedColumn<String> planningRate = GeneratedColumn<String>(
    'planning_rate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _planningRateBaseMeta = const VerificationMeta(
    'planningRateBase',
  );
  @override
  late final GeneratedColumn<String> planningRateBase = GeneratedColumn<String>(
    'planning_rate_base',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _planningRateQuoteMeta = const VerificationMeta(
    'planningRateQuote',
  );
  @override
  late final GeneratedColumn<String> planningRateQuote =
      GeneratedColumn<String>(
        'planning_rate_quote',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES currency (code)',
        ),
      );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
  );
  static const VerificationMeta _incomeSeriesIdMeta = const VerificationMeta(
    'incomeSeriesId',
  );
  @override
  late final GeneratedColumn<String> incomeSeriesId = GeneratedColumn<String>(
    'income_series_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES series (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
    mode,
    period,
    startDay,
    scopeJurisdiction,
    planningRate,
    planningRateBase,
    planningRateQuote,
    isActive,
    incomeSeriesId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('start_day')) {
      context.handle(
        _startDayMeta,
        startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta),
      );
    } else if (isInserting) {
      context.missing(_startDayMeta);
    }
    if (data.containsKey('scope_jurisdiction')) {
      context.handle(
        _scopeJurisdictionMeta,
        scopeJurisdiction.isAcceptableOrUnknown(
          data['scope_jurisdiction']!,
          _scopeJurisdictionMeta,
        ),
      );
    }
    if (data.containsKey('planning_rate')) {
      context.handle(
        _planningRateMeta,
        planningRate.isAcceptableOrUnknown(
          data['planning_rate']!,
          _planningRateMeta,
        ),
      );
    }
    if (data.containsKey('planning_rate_base')) {
      context.handle(
        _planningRateBaseMeta,
        planningRateBase.isAcceptableOrUnknown(
          data['planning_rate_base']!,
          _planningRateBaseMeta,
        ),
      );
    }
    if (data.containsKey('planning_rate_quote')) {
      context.handle(
        _planningRateQuoteMeta,
        planningRateQuote.isAcceptableOrUnknown(
          data['planning_rate_quote']!,
          _planningRateQuoteMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    } else if (isInserting) {
      context.missing(_isActiveMeta);
    }
    if (data.containsKey('income_series_id')) {
      context.handle(
        _incomeSeriesIdMeta,
        incomeSeriesId.isAcceptableOrUnknown(
          data['income_series_id']!,
          _incomeSeriesIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BudgetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $BudgetTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $BudgetTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $BudgetTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      mode: $BudgetTableTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}mode'],
        )!,
      ),
      period: $BudgetTableTable.$converterperiod.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}period'],
        )!,
      ),
      startDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_day'],
      )!,
      scopeJurisdiction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_jurisdiction'],
      ),
      planningRate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}planning_rate'],
      ),
      planningRateBase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}planning_rate_base'],
      ),
      planningRateQuote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}planning_rate_quote'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      incomeSeriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}income_series_id'],
      ),
    );
  }

  @override
  $BudgetTableTable createAlias(String alias) {
    return $BudgetTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<BudgetMode, String> $convertermode = const EnumConverter(
    BudgetMode.values,
  );
  static TypeConverter<BudgetPeriod, String> $converterperiod =
      const EnumConverter(BudgetPeriod.values);
  @override
  bool get isStrict => true;
}

class BudgetRow extends DataClass implements Insertable<BudgetRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// Empty as long as there is one budget: no screen shows it.
  final String name;
  final BudgetMode mode;
  final BudgetPeriod period;
  final int startDay;
  final String? scopeJurisdiction;

  /// How much of the quote one of the base is worth. The three go together.
  final String? planningRate;
  final String? planningRateBase;
  final String? planningRateQuote;
  final bool isActive;

  /// The income whose days begin each period, with `pay_cycle` alone.
  final String? incomeSeriesId;
  const BudgetRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.name,
    required this.mode,
    required this.period,
    required this.startDay,
    this.scopeJurisdiction,
    this.planningRate,
    this.planningRateBase,
    this.planningRateQuote,
    required this.isActive,
    this.incomeSeriesId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $BudgetTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $BudgetTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $BudgetTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['name'] = Variable<String>(name);
    {
      map['mode'] = Variable<String>(
        $BudgetTableTable.$convertermode.toSql(mode),
      );
    }
    {
      map['period'] = Variable<String>(
        $BudgetTableTable.$converterperiod.toSql(period),
      );
    }
    map['start_day'] = Variable<int>(startDay);
    if (!nullToAbsent || scopeJurisdiction != null) {
      map['scope_jurisdiction'] = Variable<String>(scopeJurisdiction);
    }
    if (!nullToAbsent || planningRate != null) {
      map['planning_rate'] = Variable<String>(planningRate);
    }
    if (!nullToAbsent || planningRateBase != null) {
      map['planning_rate_base'] = Variable<String>(planningRateBase);
    }
    if (!nullToAbsent || planningRateQuote != null) {
      map['planning_rate_quote'] = Variable<String>(planningRateQuote);
    }
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || incomeSeriesId != null) {
      map['income_series_id'] = Variable<String>(incomeSeriesId);
    }
    return map;
  }

  BudgetTableCompanion toCompanion(bool nullToAbsent) {
    return BudgetTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      name: Value(name),
      mode: Value(mode),
      period: Value(period),
      startDay: Value(startDay),
      scopeJurisdiction: scopeJurisdiction == null && nullToAbsent
          ? const Value.absent()
          : Value(scopeJurisdiction),
      planningRate: planningRate == null && nullToAbsent
          ? const Value.absent()
          : Value(planningRate),
      planningRateBase: planningRateBase == null && nullToAbsent
          ? const Value.absent()
          : Value(planningRateBase),
      planningRateQuote: planningRateQuote == null && nullToAbsent
          ? const Value.absent()
          : Value(planningRateQuote),
      isActive: Value(isActive),
      incomeSeriesId: incomeSeriesId == null && nullToAbsent
          ? const Value.absent()
          : Value(incomeSeriesId),
    );
  }

  factory BudgetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      name: serializer.fromJson<String>(json['name']),
      mode: serializer.fromJson<BudgetMode>(json['mode']),
      period: serializer.fromJson<BudgetPeriod>(json['period']),
      startDay: serializer.fromJson<int>(json['startDay']),
      scopeJurisdiction: serializer.fromJson<String?>(
        json['scopeJurisdiction'],
      ),
      planningRate: serializer.fromJson<String?>(json['planningRate']),
      planningRateBase: serializer.fromJson<String?>(json['planningRateBase']),
      planningRateQuote: serializer.fromJson<String?>(
        json['planningRateQuote'],
      ),
      isActive: serializer.fromJson<bool>(json['isActive']),
      incomeSeriesId: serializer.fromJson<String?>(json['incomeSeriesId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'name': serializer.toJson<String>(name),
      'mode': serializer.toJson<BudgetMode>(mode),
      'period': serializer.toJson<BudgetPeriod>(period),
      'startDay': serializer.toJson<int>(startDay),
      'scopeJurisdiction': serializer.toJson<String?>(scopeJurisdiction),
      'planningRate': serializer.toJson<String?>(planningRate),
      'planningRateBase': serializer.toJson<String?>(planningRateBase),
      'planningRateQuote': serializer.toJson<String?>(planningRateQuote),
      'isActive': serializer.toJson<bool>(isActive),
      'incomeSeriesId': serializer.toJson<String?>(incomeSeriesId),
    };
  }

  BudgetRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? name,
    BudgetMode? mode,
    BudgetPeriod? period,
    int? startDay,
    Value<String?> scopeJurisdiction = const Value.absent(),
    Value<String?> planningRate = const Value.absent(),
    Value<String?> planningRateBase = const Value.absent(),
    Value<String?> planningRateQuote = const Value.absent(),
    bool? isActive,
    Value<String?> incomeSeriesId = const Value.absent(),
  }) => BudgetRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    name: name ?? this.name,
    mode: mode ?? this.mode,
    period: period ?? this.period,
    startDay: startDay ?? this.startDay,
    scopeJurisdiction: scopeJurisdiction.present
        ? scopeJurisdiction.value
        : this.scopeJurisdiction,
    planningRate: planningRate.present ? planningRate.value : this.planningRate,
    planningRateBase: planningRateBase.present
        ? planningRateBase.value
        : this.planningRateBase,
    planningRateQuote: planningRateQuote.present
        ? planningRateQuote.value
        : this.planningRateQuote,
    isActive: isActive ?? this.isActive,
    incomeSeriesId: incomeSeriesId.present
        ? incomeSeriesId.value
        : this.incomeSeriesId,
  );
  BudgetRow copyWithCompanion(BudgetTableCompanion data) {
    return BudgetRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      name: data.name.present ? data.name.value : this.name,
      mode: data.mode.present ? data.mode.value : this.mode,
      period: data.period.present ? data.period.value : this.period,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      scopeJurisdiction: data.scopeJurisdiction.present
          ? data.scopeJurisdiction.value
          : this.scopeJurisdiction,
      planningRate: data.planningRate.present
          ? data.planningRate.value
          : this.planningRate,
      planningRateBase: data.planningRateBase.present
          ? data.planningRateBase.value
          : this.planningRateBase,
      planningRateQuote: data.planningRateQuote.present
          ? data.planningRateQuote.value
          : this.planningRateQuote,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      incomeSeriesId: data.incomeSeriesId.present
          ? data.incomeSeriesId.value
          : this.incomeSeriesId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('mode: $mode, ')
          ..write('period: $period, ')
          ..write('startDay: $startDay, ')
          ..write('scopeJurisdiction: $scopeJurisdiction, ')
          ..write('planningRate: $planningRate, ')
          ..write('planningRateBase: $planningRateBase, ')
          ..write('planningRateQuote: $planningRateQuote, ')
          ..write('isActive: $isActive, ')
          ..write('incomeSeriesId: $incomeSeriesId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    name,
    mode,
    period,
    startDay,
    scopeJurisdiction,
    planningRate,
    planningRateBase,
    planningRateQuote,
    isActive,
    incomeSeriesId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.name == this.name &&
          other.mode == this.mode &&
          other.period == this.period &&
          other.startDay == this.startDay &&
          other.scopeJurisdiction == this.scopeJurisdiction &&
          other.planningRate == this.planningRate &&
          other.planningRateBase == this.planningRateBase &&
          other.planningRateQuote == this.planningRateQuote &&
          other.isActive == this.isActive &&
          other.incomeSeriesId == this.incomeSeriesId);
}

class BudgetTableCompanion extends UpdateCompanion<BudgetRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> name;
  final Value<BudgetMode> mode;
  final Value<BudgetPeriod> period;
  final Value<int> startDay;
  final Value<String?> scopeJurisdiction;
  final Value<String?> planningRate;
  final Value<String?> planningRateBase;
  final Value<String?> planningRateQuote;
  final Value<bool> isActive;
  final Value<String?> incomeSeriesId;
  final Value<int> rowid;
  const BudgetTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.name = const Value.absent(),
    this.mode = const Value.absent(),
    this.period = const Value.absent(),
    this.startDay = const Value.absent(),
    this.scopeJurisdiction = const Value.absent(),
    this.planningRate = const Value.absent(),
    this.planningRateBase = const Value.absent(),
    this.planningRateQuote = const Value.absent(),
    this.isActive = const Value.absent(),
    this.incomeSeriesId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String name,
    required BudgetMode mode,
    required BudgetPeriod period,
    required int startDay,
    this.scopeJurisdiction = const Value.absent(),
    this.planningRate = const Value.absent(),
    this.planningRateBase = const Value.absent(),
    this.planningRateQuote = const Value.absent(),
    required bool isActive,
    this.incomeSeriesId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       name = Value(name),
       mode = Value(mode),
       period = Value(period),
       startDay = Value(startDay),
       isActive = Value(isActive);
  static Insertable<BudgetRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? name,
    Expression<String>? mode,
    Expression<String>? period,
    Expression<int>? startDay,
    Expression<String>? scopeJurisdiction,
    Expression<String>? planningRate,
    Expression<String>? planningRateBase,
    Expression<String>? planningRateQuote,
    Expression<bool>? isActive,
    Expression<String>? incomeSeriesId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (name != null) 'name': name,
      if (mode != null) 'mode': mode,
      if (period != null) 'period': period,
      if (startDay != null) 'start_day': startDay,
      if (scopeJurisdiction != null) 'scope_jurisdiction': scopeJurisdiction,
      if (planningRate != null) 'planning_rate': planningRate,
      if (planningRateBase != null) 'planning_rate_base': planningRateBase,
      if (planningRateQuote != null) 'planning_rate_quote': planningRateQuote,
      if (isActive != null) 'is_active': isActive,
      if (incomeSeriesId != null) 'income_series_id': incomeSeriesId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? name,
    Value<BudgetMode>? mode,
    Value<BudgetPeriod>? period,
    Value<int>? startDay,
    Value<String?>? scopeJurisdiction,
    Value<String?>? planningRate,
    Value<String?>? planningRateBase,
    Value<String?>? planningRateQuote,
    Value<bool>? isActive,
    Value<String?>? incomeSeriesId,
    Value<int>? rowid,
  }) {
    return BudgetTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      name: name ?? this.name,
      mode: mode ?? this.mode,
      period: period ?? this.period,
      startDay: startDay ?? this.startDay,
      scopeJurisdiction: scopeJurisdiction ?? this.scopeJurisdiction,
      planningRate: planningRate ?? this.planningRate,
      planningRateBase: planningRateBase ?? this.planningRateBase,
      planningRateQuote: planningRateQuote ?? this.planningRateQuote,
      isActive: isActive ?? this.isActive,
      incomeSeriesId: incomeSeriesId ?? this.incomeSeriesId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $BudgetTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $BudgetTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $BudgetTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(
        $BudgetTableTable.$convertermode.toSql(mode.value),
      );
    }
    if (period.present) {
      map['period'] = Variable<String>(
        $BudgetTableTable.$converterperiod.toSql(period.value),
      );
    }
    if (startDay.present) {
      map['start_day'] = Variable<int>(startDay.value);
    }
    if (scopeJurisdiction.present) {
      map['scope_jurisdiction'] = Variable<String>(scopeJurisdiction.value);
    }
    if (planningRate.present) {
      map['planning_rate'] = Variable<String>(planningRate.value);
    }
    if (planningRateBase.present) {
      map['planning_rate_base'] = Variable<String>(planningRateBase.value);
    }
    if (planningRateQuote.present) {
      map['planning_rate_quote'] = Variable<String>(planningRateQuote.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (incomeSeriesId.present) {
      map['income_series_id'] = Variable<String>(incomeSeriesId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('name: $name, ')
          ..write('mode: $mode, ')
          ..write('period: $period, ')
          ..write('startDay: $startDay, ')
          ..write('scopeJurisdiction: $scopeJurisdiction, ')
          ..write('planningRate: $planningRate, ')
          ..write('planningRateBase: $planningRateBase, ')
          ..write('planningRateQuote: $planningRateQuote, ')
          ..write('isActive: $isActive, ')
          ..write('incomeSeriesId: $incomeSeriesId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetLineTableTable extends BudgetLineTable
    with TableInfo<$BudgetLineTableTable, BudgetLineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetLineTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BudgetLineTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BudgetLineTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($BudgetLineTableTable.$converterdeletedAtn);
  static const VerificationMeta _budgetIdMeta = const VerificationMeta(
    'budgetId',
  );
  @override
  late final GeneratedColumn<String> budgetId = GeneratedColumn<String>(
    'budget_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES budget (id)',
    ),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES category (id)',
    ),
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<LimitSpan, String> span =
      GeneratedColumn<String>(
        'span',
        aliasedName,
        false,
        check: () => span.isIn(const ['period', 'year']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LimitSpan>($BudgetLineTableTable.$converterspan);
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> effectiveFrom =
      GeneratedColumn<String>(
        'effective_from',
        aliasedName,
        false,
        check: () => isDay(effectiveFrom),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($BudgetLineTableTable.$convertereffectiveFrom);
  static const VerificationMeta _limitMinorMeta = const VerificationMeta(
    'limitMinor',
  );
  @override
  late final GeneratedColumn<int> limitMinor = GeneratedColumn<int>(
    'limit_minor',
    aliasedName,
    true,
    check: () => ComparableExpr(limitMinor).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<CountBasis, String> countBasis =
      GeneratedColumn<String>(
        'count_basis',
        aliasedName,
        false,
        check: () =>
            countBasis.isIn(const ['account_amount', 'original_amount']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<CountBasis>($BudgetLineTableTable.$convertercountBasis);
  @override
  late final GeneratedColumnWithTypeConverter<CarryOver, String>
  rolloverPolicy = GeneratedColumn<String>(
    'rollover_policy',
    aliasedName,
    false,
    check: () =>
        rolloverPolicy.isIn(const ['none', 'carry_surplus', 'carry_both']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<CarryOver>($BudgetLineTableTable.$converterrolloverPolicy);
  @override
  late final GeneratedColumnWithTypeConverter<LimitOrigin, String> origin =
      GeneratedColumn<String>(
        'origin',
        aliasedName,
        false,
        check: () => origin.isIn(const ['user', 'proposed']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<LimitOrigin>($BudgetLineTableTable.$converterorigin);
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    budgetId,
    categoryId,
    currency,
    span,
    effectiveFrom,
    limitMinor,
    countBasis,
    rolloverPolicy,
    origin,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_line';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetLineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('budget_id')) {
      context.handle(
        _budgetIdMeta,
        budgetId.isAcceptableOrUnknown(data['budget_id']!, _budgetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_budgetIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    } else if (isInserting) {
      context.missing(_currencyMeta);
    }
    if (data.containsKey('limit_minor')) {
      context.handle(
        _limitMinorMeta,
        limitMinor.isAcceptableOrUnknown(data['limit_minor']!, _limitMinorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {budgetId, categoryId, currency, span, effectiveFrom},
  ];
  @override
  BudgetLineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetLineRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $BudgetLineTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $BudgetLineTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $BudgetLineTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      budgetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}budget_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      )!,
      span: $BudgetLineTableTable.$converterspan.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}span'],
        )!,
      ),
      effectiveFrom: $BudgetLineTableTable.$convertereffectiveFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_from'],
        )!,
      ),
      limitMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}limit_minor'],
      ),
      countBasis: $BudgetLineTableTable.$convertercountBasis.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}count_basis'],
        )!,
      ),
      rolloverPolicy: $BudgetLineTableTable.$converterrolloverPolicy.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}rollover_policy'],
        )!,
      ),
      origin: $BudgetLineTableTable.$converterorigin.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}origin'],
        )!,
      ),
    );
  }

  @override
  $BudgetLineTableTable createAlias(String alias) {
    return $BudgetLineTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<LimitSpan, String> $converterspan = const EnumConverter(
    LimitSpan.values,
  );
  static TypeConverter<Day, String> $convertereffectiveFrom =
      const DayConverter();
  static TypeConverter<CountBasis, String> $convertercountBasis =
      const EnumConverter(CountBasis.values);
  static TypeConverter<CarryOver, String> $converterrolloverPolicy =
      const EnumConverter(CarryOver.values);
  static TypeConverter<LimitOrigin, String> $converterorigin =
      const EnumConverter(LimitOrigin.values);
  @override
  bool get isStrict => true;
}

class BudgetLineRow extends DataClass implements Insertable<BudgetLineRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String budgetId;
  final String categoryId;
  final String currency;
  final LimitSpan span;
  final Day effectiveFrom;

  /// Null when the line has no limit from that day on.
  final int? limitMinor;
  final CountBasis countBasis;
  final CarryOver rolloverPolicy;
  final LimitOrigin origin;
  const BudgetLineRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.budgetId,
    required this.categoryId,
    required this.currency,
    required this.span,
    required this.effectiveFrom,
    this.limitMinor,
    required this.countBasis,
    required this.rolloverPolicy,
    required this.origin,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $BudgetLineTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $BudgetLineTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $BudgetLineTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['budget_id'] = Variable<String>(budgetId);
    map['category_id'] = Variable<String>(categoryId);
    map['currency'] = Variable<String>(currency);
    {
      map['span'] = Variable<String>(
        $BudgetLineTableTable.$converterspan.toSql(span),
      );
    }
    {
      map['effective_from'] = Variable<String>(
        $BudgetLineTableTable.$convertereffectiveFrom.toSql(effectiveFrom),
      );
    }
    if (!nullToAbsent || limitMinor != null) {
      map['limit_minor'] = Variable<int>(limitMinor);
    }
    {
      map['count_basis'] = Variable<String>(
        $BudgetLineTableTable.$convertercountBasis.toSql(countBasis),
      );
    }
    {
      map['rollover_policy'] = Variable<String>(
        $BudgetLineTableTable.$converterrolloverPolicy.toSql(rolloverPolicy),
      );
    }
    {
      map['origin'] = Variable<String>(
        $BudgetLineTableTable.$converterorigin.toSql(origin),
      );
    }
    return map;
  }

  BudgetLineTableCompanion toCompanion(bool nullToAbsent) {
    return BudgetLineTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      budgetId: Value(budgetId),
      categoryId: Value(categoryId),
      currency: Value(currency),
      span: Value(span),
      effectiveFrom: Value(effectiveFrom),
      limitMinor: limitMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(limitMinor),
      countBasis: Value(countBasis),
      rolloverPolicy: Value(rolloverPolicy),
      origin: Value(origin),
    );
  }

  factory BudgetLineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetLineRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      budgetId: serializer.fromJson<String>(json['budgetId']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      currency: serializer.fromJson<String>(json['currency']),
      span: serializer.fromJson<LimitSpan>(json['span']),
      effectiveFrom: serializer.fromJson<Day>(json['effectiveFrom']),
      limitMinor: serializer.fromJson<int?>(json['limitMinor']),
      countBasis: serializer.fromJson<CountBasis>(json['countBasis']),
      rolloverPolicy: serializer.fromJson<CarryOver>(json['rolloverPolicy']),
      origin: serializer.fromJson<LimitOrigin>(json['origin']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'budgetId': serializer.toJson<String>(budgetId),
      'categoryId': serializer.toJson<String>(categoryId),
      'currency': serializer.toJson<String>(currency),
      'span': serializer.toJson<LimitSpan>(span),
      'effectiveFrom': serializer.toJson<Day>(effectiveFrom),
      'limitMinor': serializer.toJson<int?>(limitMinor),
      'countBasis': serializer.toJson<CountBasis>(countBasis),
      'rolloverPolicy': serializer.toJson<CarryOver>(rolloverPolicy),
      'origin': serializer.toJson<LimitOrigin>(origin),
    };
  }

  BudgetLineRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? budgetId,
    String? categoryId,
    String? currency,
    LimitSpan? span,
    Day? effectiveFrom,
    Value<int?> limitMinor = const Value.absent(),
    CountBasis? countBasis,
    CarryOver? rolloverPolicy,
    LimitOrigin? origin,
  }) => BudgetLineRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    budgetId: budgetId ?? this.budgetId,
    categoryId: categoryId ?? this.categoryId,
    currency: currency ?? this.currency,
    span: span ?? this.span,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    limitMinor: limitMinor.present ? limitMinor.value : this.limitMinor,
    countBasis: countBasis ?? this.countBasis,
    rolloverPolicy: rolloverPolicy ?? this.rolloverPolicy,
    origin: origin ?? this.origin,
  );
  BudgetLineRow copyWithCompanion(BudgetLineTableCompanion data) {
    return BudgetLineRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      budgetId: data.budgetId.present ? data.budgetId.value : this.budgetId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      currency: data.currency.present ? data.currency.value : this.currency,
      span: data.span.present ? data.span.value : this.span,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      limitMinor: data.limitMinor.present
          ? data.limitMinor.value
          : this.limitMinor,
      countBasis: data.countBasis.present
          ? data.countBasis.value
          : this.countBasis,
      rolloverPolicy: data.rolloverPolicy.present
          ? data.rolloverPolicy.value
          : this.rolloverPolicy,
      origin: data.origin.present ? data.origin.value : this.origin,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetLineRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('budgetId: $budgetId, ')
          ..write('categoryId: $categoryId, ')
          ..write('currency: $currency, ')
          ..write('span: $span, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('limitMinor: $limitMinor, ')
          ..write('countBasis: $countBasis, ')
          ..write('rolloverPolicy: $rolloverPolicy, ')
          ..write('origin: $origin')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    budgetId,
    categoryId,
    currency,
    span,
    effectiveFrom,
    limitMinor,
    countBasis,
    rolloverPolicy,
    origin,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetLineRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.budgetId == this.budgetId &&
          other.categoryId == this.categoryId &&
          other.currency == this.currency &&
          other.span == this.span &&
          other.effectiveFrom == this.effectiveFrom &&
          other.limitMinor == this.limitMinor &&
          other.countBasis == this.countBasis &&
          other.rolloverPolicy == this.rolloverPolicy &&
          other.origin == this.origin);
}

class BudgetLineTableCompanion extends UpdateCompanion<BudgetLineRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> budgetId;
  final Value<String> categoryId;
  final Value<String> currency;
  final Value<LimitSpan> span;
  final Value<Day> effectiveFrom;
  final Value<int?> limitMinor;
  final Value<CountBasis> countBasis;
  final Value<CarryOver> rolloverPolicy;
  final Value<LimitOrigin> origin;
  final Value<int> rowid;
  const BudgetLineTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.budgetId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.currency = const Value.absent(),
    this.span = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.limitMinor = const Value.absent(),
    this.countBasis = const Value.absent(),
    this.rolloverPolicy = const Value.absent(),
    this.origin = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetLineTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String budgetId,
    required String categoryId,
    required String currency,
    required LimitSpan span,
    required Day effectiveFrom,
    this.limitMinor = const Value.absent(),
    required CountBasis countBasis,
    required CarryOver rolloverPolicy,
    required LimitOrigin origin,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       budgetId = Value(budgetId),
       categoryId = Value(categoryId),
       currency = Value(currency),
       span = Value(span),
       effectiveFrom = Value(effectiveFrom),
       countBasis = Value(countBasis),
       rolloverPolicy = Value(rolloverPolicy),
       origin = Value(origin);
  static Insertable<BudgetLineRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? budgetId,
    Expression<String>? categoryId,
    Expression<String>? currency,
    Expression<String>? span,
    Expression<String>? effectiveFrom,
    Expression<int>? limitMinor,
    Expression<String>? countBasis,
    Expression<String>? rolloverPolicy,
    Expression<String>? origin,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (budgetId != null) 'budget_id': budgetId,
      if (categoryId != null) 'category_id': categoryId,
      if (currency != null) 'currency': currency,
      if (span != null) 'span': span,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (limitMinor != null) 'limit_minor': limitMinor,
      if (countBasis != null) 'count_basis': countBasis,
      if (rolloverPolicy != null) 'rollover_policy': rolloverPolicy,
      if (origin != null) 'origin': origin,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetLineTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? budgetId,
    Value<String>? categoryId,
    Value<String>? currency,
    Value<LimitSpan>? span,
    Value<Day>? effectiveFrom,
    Value<int?>? limitMinor,
    Value<CountBasis>? countBasis,
    Value<CarryOver>? rolloverPolicy,
    Value<LimitOrigin>? origin,
    Value<int>? rowid,
  }) {
    return BudgetLineTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      budgetId: budgetId ?? this.budgetId,
      categoryId: categoryId ?? this.categoryId,
      currency: currency ?? this.currency,
      span: span ?? this.span,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      limitMinor: limitMinor ?? this.limitMinor,
      countBasis: countBasis ?? this.countBasis,
      rolloverPolicy: rolloverPolicy ?? this.rolloverPolicy,
      origin: origin ?? this.origin,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $BudgetLineTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $BudgetLineTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $BudgetLineTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (budgetId.present) {
      map['budget_id'] = Variable<String>(budgetId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (span.present) {
      map['span'] = Variable<String>(
        $BudgetLineTableTable.$converterspan.toSql(span.value),
      );
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(
        $BudgetLineTableTable.$convertereffectiveFrom.toSql(
          effectiveFrom.value,
        ),
      );
    }
    if (limitMinor.present) {
      map['limit_minor'] = Variable<int>(limitMinor.value);
    }
    if (countBasis.present) {
      map['count_basis'] = Variable<String>(
        $BudgetLineTableTable.$convertercountBasis.toSql(countBasis.value),
      );
    }
    if (rolloverPolicy.present) {
      map['rollover_policy'] = Variable<String>(
        $BudgetLineTableTable.$converterrolloverPolicy.toSql(
          rolloverPolicy.value,
        ),
      );
    }
    if (origin.present) {
      map['origin'] = Variable<String>(
        $BudgetLineTableTable.$converterorigin.toSql(origin.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetLineTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('budgetId: $budgetId, ')
          ..write('categoryId: $categoryId, ')
          ..write('currency: $currency, ')
          ..write('span: $span, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('limitMinor: $limitMinor, ')
          ..write('countBasis: $countBasis, ')
          ..write('rolloverPolicy: $rolloverPolicy, ')
          ..write('origin: $origin, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BudgetCycleTableTable extends BudgetCycleTable
    with TableInfo<$BudgetCycleTableTable, BudgetCycleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BudgetCycleTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BudgetCycleTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($BudgetCycleTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($BudgetCycleTableTable.$converterdeletedAtn);
  static const VerificationMeta _budgetIdMeta = const VerificationMeta(
    'budgetId',
  );
  @override
  late final GeneratedColumn<String> budgetId = GeneratedColumn<String>(
    'budget_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES budget (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> effectiveFrom =
      GeneratedColumn<String>(
        'effective_from',
        aliasedName,
        false,
        check: () => isDay(effectiveFrom),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($BudgetCycleTableTable.$convertereffectiveFrom);
  @override
  late final GeneratedColumnWithTypeConverter<BudgetPeriod, String> period =
      GeneratedColumn<String>(
        'period',
        aliasedName,
        false,
        check: () =>
            period.isIn(const ['monthly', 'weekly', 'pay_cycle', 'custom']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BudgetPeriod>($BudgetCycleTableTable.$converterperiod);
  static const VerificationMeta _startDayMeta = const VerificationMeta(
    'startDay',
  );
  @override
  late final GeneratedColumn<int> startDay = GeneratedColumn<int>(
    'start_day',
    aliasedName,
    false,
    check: () => ComparableExpr(startDay).isBetweenValues(1, 28),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _limitsMeta = const VerificationMeta('limits');
  @override
  late final GeneratedColumn<String> limits = GeneratedColumn<String>(
    'limits',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _incomeSeriesIdMeta = const VerificationMeta(
    'incomeSeriesId',
  );
  @override
  late final GeneratedColumn<String> incomeSeriesId = GeneratedColumn<String>(
    'income_series_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES series (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    budgetId,
    effectiveFrom,
    period,
    startDay,
    limits,
    incomeSeriesId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'budget_cycle';
  @override
  VerificationContext validateIntegrity(
    Insertable<BudgetCycleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('budget_id')) {
      context.handle(
        _budgetIdMeta,
        budgetId.isAcceptableOrUnknown(data['budget_id']!, _budgetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_budgetIdMeta);
    }
    if (data.containsKey('start_day')) {
      context.handle(
        _startDayMeta,
        startDay.isAcceptableOrUnknown(data['start_day']!, _startDayMeta),
      );
    } else if (isInserting) {
      context.missing(_startDayMeta);
    }
    if (data.containsKey('limits')) {
      context.handle(
        _limitsMeta,
        limits.isAcceptableOrUnknown(data['limits']!, _limitsMeta),
      );
    } else if (isInserting) {
      context.missing(_limitsMeta);
    }
    if (data.containsKey('income_series_id')) {
      context.handle(
        _incomeSeriesIdMeta,
        incomeSeriesId.isAcceptableOrUnknown(
          data['income_series_id']!,
          _incomeSeriesIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {budgetId, effectiveFrom},
  ];
  @override
  BudgetCycleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BudgetCycleRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $BudgetCycleTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $BudgetCycleTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $BudgetCycleTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      budgetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}budget_id'],
      )!,
      effectiveFrom: $BudgetCycleTableTable.$convertereffectiveFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_from'],
        )!,
      ),
      period: $BudgetCycleTableTable.$converterperiod.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}period'],
        )!,
      ),
      startDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_day'],
      )!,
      limits: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}limits'],
      )!,
      incomeSeriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}income_series_id'],
      ),
    );
  }

  @override
  $BudgetCycleTableTable createAlias(String alias) {
    return $BudgetCycleTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $convertereffectiveFrom =
      const DayConverter();
  static TypeConverter<BudgetPeriod, String> $converterperiod =
      const EnumConverter(BudgetPeriod.values);
  @override
  bool get isStrict => true;
}

class BudgetCycleRow extends DataClass implements Insertable<BudgetCycleRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String budgetId;
  final Day effectiveFrom;
  final BudgetPeriod period;
  final int startDay;

  /// What the limits said before it and after it, so that it can be taken back
  /// until it begins (see `limits_kept.dart`).
  final String limits;

  /// The income whose days begin each period, with `pay_cycle` alone.
  final String? incomeSeriesId;
  const BudgetCycleRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.budgetId,
    required this.effectiveFrom,
    required this.period,
    required this.startDay,
    required this.limits,
    this.incomeSeriesId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $BudgetCycleTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $BudgetCycleTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $BudgetCycleTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['budget_id'] = Variable<String>(budgetId);
    {
      map['effective_from'] = Variable<String>(
        $BudgetCycleTableTable.$convertereffectiveFrom.toSql(effectiveFrom),
      );
    }
    {
      map['period'] = Variable<String>(
        $BudgetCycleTableTable.$converterperiod.toSql(period),
      );
    }
    map['start_day'] = Variable<int>(startDay);
    map['limits'] = Variable<String>(limits);
    if (!nullToAbsent || incomeSeriesId != null) {
      map['income_series_id'] = Variable<String>(incomeSeriesId);
    }
    return map;
  }

  BudgetCycleTableCompanion toCompanion(bool nullToAbsent) {
    return BudgetCycleTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      budgetId: Value(budgetId),
      effectiveFrom: Value(effectiveFrom),
      period: Value(period),
      startDay: Value(startDay),
      limits: Value(limits),
      incomeSeriesId: incomeSeriesId == null && nullToAbsent
          ? const Value.absent()
          : Value(incomeSeriesId),
    );
  }

  factory BudgetCycleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BudgetCycleRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      budgetId: serializer.fromJson<String>(json['budgetId']),
      effectiveFrom: serializer.fromJson<Day>(json['effectiveFrom']),
      period: serializer.fromJson<BudgetPeriod>(json['period']),
      startDay: serializer.fromJson<int>(json['startDay']),
      limits: serializer.fromJson<String>(json['limits']),
      incomeSeriesId: serializer.fromJson<String?>(json['incomeSeriesId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'budgetId': serializer.toJson<String>(budgetId),
      'effectiveFrom': serializer.toJson<Day>(effectiveFrom),
      'period': serializer.toJson<BudgetPeriod>(period),
      'startDay': serializer.toJson<int>(startDay),
      'limits': serializer.toJson<String>(limits),
      'incomeSeriesId': serializer.toJson<String?>(incomeSeriesId),
    };
  }

  BudgetCycleRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? budgetId,
    Day? effectiveFrom,
    BudgetPeriod? period,
    int? startDay,
    String? limits,
    Value<String?> incomeSeriesId = const Value.absent(),
  }) => BudgetCycleRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    budgetId: budgetId ?? this.budgetId,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    period: period ?? this.period,
    startDay: startDay ?? this.startDay,
    limits: limits ?? this.limits,
    incomeSeriesId: incomeSeriesId.present
        ? incomeSeriesId.value
        : this.incomeSeriesId,
  );
  BudgetCycleRow copyWithCompanion(BudgetCycleTableCompanion data) {
    return BudgetCycleRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      budgetId: data.budgetId.present ? data.budgetId.value : this.budgetId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      period: data.period.present ? data.period.value : this.period,
      startDay: data.startDay.present ? data.startDay.value : this.startDay,
      limits: data.limits.present ? data.limits.value : this.limits,
      incomeSeriesId: data.incomeSeriesId.present
          ? data.incomeSeriesId.value
          : this.incomeSeriesId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BudgetCycleRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('budgetId: $budgetId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('period: $period, ')
          ..write('startDay: $startDay, ')
          ..write('limits: $limits, ')
          ..write('incomeSeriesId: $incomeSeriesId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    budgetId,
    effectiveFrom,
    period,
    startDay,
    limits,
    incomeSeriesId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetCycleRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.budgetId == this.budgetId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.period == this.period &&
          other.startDay == this.startDay &&
          other.limits == this.limits &&
          other.incomeSeriesId == this.incomeSeriesId);
}

class BudgetCycleTableCompanion extends UpdateCompanion<BudgetCycleRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> budgetId;
  final Value<Day> effectiveFrom;
  final Value<BudgetPeriod> period;
  final Value<int> startDay;
  final Value<String> limits;
  final Value<String?> incomeSeriesId;
  final Value<int> rowid;
  const BudgetCycleTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.budgetId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.period = const Value.absent(),
    this.startDay = const Value.absent(),
    this.limits = const Value.absent(),
    this.incomeSeriesId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BudgetCycleTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String budgetId,
    required Day effectiveFrom,
    required BudgetPeriod period,
    required int startDay,
    required String limits,
    this.incomeSeriesId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       budgetId = Value(budgetId),
       effectiveFrom = Value(effectiveFrom),
       period = Value(period),
       startDay = Value(startDay),
       limits = Value(limits);
  static Insertable<BudgetCycleRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? budgetId,
    Expression<String>? effectiveFrom,
    Expression<String>? period,
    Expression<int>? startDay,
    Expression<String>? limits,
    Expression<String>? incomeSeriesId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (budgetId != null) 'budget_id': budgetId,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (period != null) 'period': period,
      if (startDay != null) 'start_day': startDay,
      if (limits != null) 'limits': limits,
      if (incomeSeriesId != null) 'income_series_id': incomeSeriesId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BudgetCycleTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? budgetId,
    Value<Day>? effectiveFrom,
    Value<BudgetPeriod>? period,
    Value<int>? startDay,
    Value<String>? limits,
    Value<String?>? incomeSeriesId,
    Value<int>? rowid,
  }) {
    return BudgetCycleTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      budgetId: budgetId ?? this.budgetId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      period: period ?? this.period,
      startDay: startDay ?? this.startDay,
      limits: limits ?? this.limits,
      incomeSeriesId: incomeSeriesId ?? this.incomeSeriesId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $BudgetCycleTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $BudgetCycleTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $BudgetCycleTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (budgetId.present) {
      map['budget_id'] = Variable<String>(budgetId.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(
        $BudgetCycleTableTable.$convertereffectiveFrom.toSql(
          effectiveFrom.value,
        ),
      );
    }
    if (period.present) {
      map['period'] = Variable<String>(
        $BudgetCycleTableTable.$converterperiod.toSql(period.value),
      );
    }
    if (startDay.present) {
      map['start_day'] = Variable<int>(startDay.value);
    }
    if (limits.present) {
      map['limits'] = Variable<String>(limits.value);
    }
    if (incomeSeriesId.present) {
      map['income_series_id'] = Variable<String>(incomeSeriesId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BudgetCycleTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('budgetId: $budgetId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('period: $period, ')
          ..write('startDay: $startDay, ')
          ..write('limits: $limits, ')
          ..write('incomeSeriesId: $incomeSeriesId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeriesTermsTableTable extends SeriesTermsTable
    with TableInfo<$SeriesTermsTableTable, SeriesTermsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeriesTermsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SeriesTermsTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SeriesTermsTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SeriesTermsTableTable.$converterdeletedAtn);
  static const VerificationMeta _seriesIdMeta = const VerificationMeta(
    'seriesId',
  );
  @override
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
    'series_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES series (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> effectiveFrom =
      GeneratedColumn<String>(
        'effective_from',
        aliasedName,
        false,
        check: () => isDay(effectiveFrom),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($SeriesTermsTableTable.$convertereffectiveFrom);
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> anchorDate =
      GeneratedColumn<String>(
        'anchor_date',
        aliasedName,
        false,
        check: () => isDay(anchorDate),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($SeriesTermsTableTable.$converteranchorDate);
  static const VerificationMeta _rruleMeta = const VerificationMeta('rrule');
  @override
  late final GeneratedColumn<String> rrule = GeneratedColumn<String>(
    'rrule',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  static const VerificationMeta _toAccountIdMeta = const VerificationMeta(
    'toAccountId',
  );
  @override
  late final GeneratedColumn<String> toAccountId = GeneratedColumn<String>(
    'to_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  static const VerificationMeta _payeeIdMeta = const VerificationMeta(
    'payeeId',
  );
  @override
  late final GeneratedColumn<String> payeeId = GeneratedColumn<String>(
    'payee_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES payee (id)',
    ),
  );
  static const VerificationMeta _chargeCurrencyMeta = const VerificationMeta(
    'chargeCurrency',
  );
  @override
  late final GeneratedColumn<String> chargeCurrency = GeneratedColumn<String>(
    'charge_currency',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _isChargeCurrencyUnknownMeta =
      const VerificationMeta('isChargeCurrencyUnknown');
  @override
  late final GeneratedColumn<bool> isChargeCurrencyUnknown =
      GeneratedColumn<bool>(
        'is_charge_currency_unknown',
        aliasedName,
        false,
        type: DriftSqlType.bool,
        requiredDuringInsert: true,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_charge_currency_unknown" IN (0, 1))',
        ),
      );
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    check: () => ComparableExpr(amountMinor).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isAmountVariableMeta = const VerificationMeta(
    'isAmountVariable',
  );
  @override
  late final GeneratedColumn<bool> isAmountVariable = GeneratedColumn<bool>(
    'is_amount_variable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_amount_variable" IN (0, 1))',
    ),
  );
  static const VerificationMeta _amountToleranceBpMeta = const VerificationMeta(
    'amountToleranceBp',
  );
  @override
  late final GeneratedColumn<int> amountToleranceBp = GeneratedColumn<int>(
    'amount_tolerance_bp',
    aliasedName,
    false,
    check: () => ComparableExpr(amountToleranceBp).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> trialEndsOn =
      GeneratedColumn<String>(
        'trial_ends_on',
        aliasedName,
        true,
        check: () => isDay(trialEndsOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($SeriesTermsTableTable.$convertertrialEndsOnn);
  static const VerificationMeta _trialAmountMinorMeta = const VerificationMeta(
    'trialAmountMinor',
  );
  @override
  late final GeneratedColumn<int> trialAmountMinor = GeneratedColumn<int>(
    'trial_amount_minor',
    aliasedName,
    true,
    check: () => ComparableExpr(trialAmountMinor).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _carefulMinorMeta = const VerificationMeta(
    'carefulMinor',
  );
  @override
  late final GeneratedColumn<int> carefulMinor = GeneratedColumn<int>(
    'careful_minor',
    aliasedName,
    true,
    check: () => ComparableExpr(carefulMinor).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    seriesId,
    effectiveFrom,
    anchorDate,
    rrule,
    accountId,
    toAccountId,
    payeeId,
    chargeCurrency,
    isChargeCurrencyUnknown,
    amountMinor,
    isAmountVariable,
    amountToleranceBp,
    trialEndsOn,
    trialAmountMinor,
    carefulMinor,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'series_terms';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeriesTermsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('series_id')) {
      context.handle(
        _seriesIdMeta,
        seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta),
      );
    } else if (isInserting) {
      context.missing(_seriesIdMeta);
    }
    if (data.containsKey('rrule')) {
      context.handle(
        _rruleMeta,
        rrule.isAcceptableOrUnknown(data['rrule']!, _rruleMeta),
      );
    } else if (isInserting) {
      context.missing(_rruleMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('to_account_id')) {
      context.handle(
        _toAccountIdMeta,
        toAccountId.isAcceptableOrUnknown(
          data['to_account_id']!,
          _toAccountIdMeta,
        ),
      );
    }
    if (data.containsKey('payee_id')) {
      context.handle(
        _payeeIdMeta,
        payeeId.isAcceptableOrUnknown(data['payee_id']!, _payeeIdMeta),
      );
    }
    if (data.containsKey('charge_currency')) {
      context.handle(
        _chargeCurrencyMeta,
        chargeCurrency.isAcceptableOrUnknown(
          data['charge_currency']!,
          _chargeCurrencyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chargeCurrencyMeta);
    }
    if (data.containsKey('is_charge_currency_unknown')) {
      context.handle(
        _isChargeCurrencyUnknownMeta,
        isChargeCurrencyUnknown.isAcceptableOrUnknown(
          data['is_charge_currency_unknown']!,
          _isChargeCurrencyUnknownMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isChargeCurrencyUnknownMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    if (data.containsKey('is_amount_variable')) {
      context.handle(
        _isAmountVariableMeta,
        isAmountVariable.isAcceptableOrUnknown(
          data['is_amount_variable']!,
          _isAmountVariableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isAmountVariableMeta);
    }
    if (data.containsKey('amount_tolerance_bp')) {
      context.handle(
        _amountToleranceBpMeta,
        amountToleranceBp.isAcceptableOrUnknown(
          data['amount_tolerance_bp']!,
          _amountToleranceBpMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountToleranceBpMeta);
    }
    if (data.containsKey('trial_amount_minor')) {
      context.handle(
        _trialAmountMinorMeta,
        trialAmountMinor.isAcceptableOrUnknown(
          data['trial_amount_minor']!,
          _trialAmountMinorMeta,
        ),
      );
    }
    if (data.containsKey('careful_minor')) {
      context.handle(
        _carefulMinorMeta,
        carefulMinor.isAcceptableOrUnknown(
          data['careful_minor']!,
          _carefulMinorMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {seriesId, effectiveFrom},
  ];
  @override
  SeriesTermsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeriesTermsRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $SeriesTermsTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SeriesTermsTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $SeriesTermsTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      seriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series_id'],
      )!,
      effectiveFrom: $SeriesTermsTableTable.$convertereffectiveFrom.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}effective_from'],
        )!,
      ),
      anchorDate: $SeriesTermsTableTable.$converteranchorDate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}anchor_date'],
        )!,
      ),
      rrule: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rrule'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      toAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}to_account_id'],
      ),
      payeeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payee_id'],
      ),
      chargeCurrency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}charge_currency'],
      )!,
      isChargeCurrencyUnknown: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_charge_currency_unknown'],
      )!,
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      isAmountVariable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_amount_variable'],
      )!,
      amountToleranceBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_tolerance_bp'],
      )!,
      trialEndsOn: $SeriesTermsTableTable.$convertertrialEndsOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}trial_ends_on'],
        ),
      ),
      trialAmountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}trial_amount_minor'],
      ),
      carefulMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}careful_minor'],
      ),
    );
  }

  @override
  $SeriesTermsTableTable createAlias(String alias) {
    return $SeriesTermsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $convertereffectiveFrom =
      const DayConverter();
  static TypeConverter<Day, String> $converteranchorDate = const DayConverter();
  static TypeConverter<Day, String> $convertertrialEndsOn =
      const DayConverter();
  static TypeConverter<Day?, String?> $convertertrialEndsOnn =
      NullAwareTypeConverter.wrap($convertertrialEndsOn);
  @override
  bool get isStrict => true;
}

class SeriesTermsRow extends DataClass implements Insertable<SeriesTermsRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String seriesId;
  final Day effectiveFrom;
  final Day anchorDate;
  final String rrule;
  final String accountId;
  final String? toAccountId;
  final String? payeeId;
  final String chargeCurrency;
  final bool isChargeCurrencyUnknown;
  final int amountMinor;
  final bool isAmountVariable;
  final int amountToleranceBp;

  /// The two go together: until when, and at which price.
  final Day? trialEndsOn;
  final int? trialAmountMinor;

  /// The least that an income can be, or the most of a bill. Only of an amount
  /// that varies.
  final int? carefulMinor;
  const SeriesTermsRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.seriesId,
    required this.effectiveFrom,
    required this.anchorDate,
    required this.rrule,
    required this.accountId,
    this.toAccountId,
    this.payeeId,
    required this.chargeCurrency,
    required this.isChargeCurrencyUnknown,
    required this.amountMinor,
    required this.isAmountVariable,
    required this.amountToleranceBp,
    this.trialEndsOn,
    this.trialAmountMinor,
    this.carefulMinor,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $SeriesTermsTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SeriesTermsTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $SeriesTermsTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['series_id'] = Variable<String>(seriesId);
    {
      map['effective_from'] = Variable<String>(
        $SeriesTermsTableTable.$convertereffectiveFrom.toSql(effectiveFrom),
      );
    }
    {
      map['anchor_date'] = Variable<String>(
        $SeriesTermsTableTable.$converteranchorDate.toSql(anchorDate),
      );
    }
    map['rrule'] = Variable<String>(rrule);
    map['account_id'] = Variable<String>(accountId);
    if (!nullToAbsent || toAccountId != null) {
      map['to_account_id'] = Variable<String>(toAccountId);
    }
    if (!nullToAbsent || payeeId != null) {
      map['payee_id'] = Variable<String>(payeeId);
    }
    map['charge_currency'] = Variable<String>(chargeCurrency);
    map['is_charge_currency_unknown'] = Variable<bool>(isChargeCurrencyUnknown);
    map['amount_minor'] = Variable<int>(amountMinor);
    map['is_amount_variable'] = Variable<bool>(isAmountVariable);
    map['amount_tolerance_bp'] = Variable<int>(amountToleranceBp);
    if (!nullToAbsent || trialEndsOn != null) {
      map['trial_ends_on'] = Variable<String>(
        $SeriesTermsTableTable.$convertertrialEndsOnn.toSql(trialEndsOn),
      );
    }
    if (!nullToAbsent || trialAmountMinor != null) {
      map['trial_amount_minor'] = Variable<int>(trialAmountMinor);
    }
    if (!nullToAbsent || carefulMinor != null) {
      map['careful_minor'] = Variable<int>(carefulMinor);
    }
    return map;
  }

  SeriesTermsTableCompanion toCompanion(bool nullToAbsent) {
    return SeriesTermsTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      seriesId: Value(seriesId),
      effectiveFrom: Value(effectiveFrom),
      anchorDate: Value(anchorDate),
      rrule: Value(rrule),
      accountId: Value(accountId),
      toAccountId: toAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(toAccountId),
      payeeId: payeeId == null && nullToAbsent
          ? const Value.absent()
          : Value(payeeId),
      chargeCurrency: Value(chargeCurrency),
      isChargeCurrencyUnknown: Value(isChargeCurrencyUnknown),
      amountMinor: Value(amountMinor),
      isAmountVariable: Value(isAmountVariable),
      amountToleranceBp: Value(amountToleranceBp),
      trialEndsOn: trialEndsOn == null && nullToAbsent
          ? const Value.absent()
          : Value(trialEndsOn),
      trialAmountMinor: trialAmountMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(trialAmountMinor),
      carefulMinor: carefulMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(carefulMinor),
    );
  }

  factory SeriesTermsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeriesTermsRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      seriesId: serializer.fromJson<String>(json['seriesId']),
      effectiveFrom: serializer.fromJson<Day>(json['effectiveFrom']),
      anchorDate: serializer.fromJson<Day>(json['anchorDate']),
      rrule: serializer.fromJson<String>(json['rrule']),
      accountId: serializer.fromJson<String>(json['accountId']),
      toAccountId: serializer.fromJson<String?>(json['toAccountId']),
      payeeId: serializer.fromJson<String?>(json['payeeId']),
      chargeCurrency: serializer.fromJson<String>(json['chargeCurrency']),
      isChargeCurrencyUnknown: serializer.fromJson<bool>(
        json['isChargeCurrencyUnknown'],
      ),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      isAmountVariable: serializer.fromJson<bool>(json['isAmountVariable']),
      amountToleranceBp: serializer.fromJson<int>(json['amountToleranceBp']),
      trialEndsOn: serializer.fromJson<Day?>(json['trialEndsOn']),
      trialAmountMinor: serializer.fromJson<int?>(json['trialAmountMinor']),
      carefulMinor: serializer.fromJson<int?>(json['carefulMinor']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'seriesId': serializer.toJson<String>(seriesId),
      'effectiveFrom': serializer.toJson<Day>(effectiveFrom),
      'anchorDate': serializer.toJson<Day>(anchorDate),
      'rrule': serializer.toJson<String>(rrule),
      'accountId': serializer.toJson<String>(accountId),
      'toAccountId': serializer.toJson<String?>(toAccountId),
      'payeeId': serializer.toJson<String?>(payeeId),
      'chargeCurrency': serializer.toJson<String>(chargeCurrency),
      'isChargeCurrencyUnknown': serializer.toJson<bool>(
        isChargeCurrencyUnknown,
      ),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'isAmountVariable': serializer.toJson<bool>(isAmountVariable),
      'amountToleranceBp': serializer.toJson<int>(amountToleranceBp),
      'trialEndsOn': serializer.toJson<Day?>(trialEndsOn),
      'trialAmountMinor': serializer.toJson<int?>(trialAmountMinor),
      'carefulMinor': serializer.toJson<int?>(carefulMinor),
    };
  }

  SeriesTermsRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? seriesId,
    Day? effectiveFrom,
    Day? anchorDate,
    String? rrule,
    String? accountId,
    Value<String?> toAccountId = const Value.absent(),
    Value<String?> payeeId = const Value.absent(),
    String? chargeCurrency,
    bool? isChargeCurrencyUnknown,
    int? amountMinor,
    bool? isAmountVariable,
    int? amountToleranceBp,
    Value<Day?> trialEndsOn = const Value.absent(),
    Value<int?> trialAmountMinor = const Value.absent(),
    Value<int?> carefulMinor = const Value.absent(),
  }) => SeriesTermsRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    seriesId: seriesId ?? this.seriesId,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
    anchorDate: anchorDate ?? this.anchorDate,
    rrule: rrule ?? this.rrule,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId.present ? toAccountId.value : this.toAccountId,
    payeeId: payeeId.present ? payeeId.value : this.payeeId,
    chargeCurrency: chargeCurrency ?? this.chargeCurrency,
    isChargeCurrencyUnknown:
        isChargeCurrencyUnknown ?? this.isChargeCurrencyUnknown,
    amountMinor: amountMinor ?? this.amountMinor,
    isAmountVariable: isAmountVariable ?? this.isAmountVariable,
    amountToleranceBp: amountToleranceBp ?? this.amountToleranceBp,
    trialEndsOn: trialEndsOn.present ? trialEndsOn.value : this.trialEndsOn,
    trialAmountMinor: trialAmountMinor.present
        ? trialAmountMinor.value
        : this.trialAmountMinor,
    carefulMinor: carefulMinor.present ? carefulMinor.value : this.carefulMinor,
  );
  SeriesTermsRow copyWithCompanion(SeriesTermsTableCompanion data) {
    return SeriesTermsRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
      anchorDate: data.anchorDate.present
          ? data.anchorDate.value
          : this.anchorDate,
      rrule: data.rrule.present ? data.rrule.value : this.rrule,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      toAccountId: data.toAccountId.present
          ? data.toAccountId.value
          : this.toAccountId,
      payeeId: data.payeeId.present ? data.payeeId.value : this.payeeId,
      chargeCurrency: data.chargeCurrency.present
          ? data.chargeCurrency.value
          : this.chargeCurrency,
      isChargeCurrencyUnknown: data.isChargeCurrencyUnknown.present
          ? data.isChargeCurrencyUnknown.value
          : this.isChargeCurrencyUnknown,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      isAmountVariable: data.isAmountVariable.present
          ? data.isAmountVariable.value
          : this.isAmountVariable,
      amountToleranceBp: data.amountToleranceBp.present
          ? data.amountToleranceBp.value
          : this.amountToleranceBp,
      trialEndsOn: data.trialEndsOn.present
          ? data.trialEndsOn.value
          : this.trialEndsOn,
      trialAmountMinor: data.trialAmountMinor.present
          ? data.trialAmountMinor.value
          : this.trialAmountMinor,
      carefulMinor: data.carefulMinor.present
          ? data.carefulMinor.value
          : this.carefulMinor,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeriesTermsRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('seriesId: $seriesId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('rrule: $rrule, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('payeeId: $payeeId, ')
          ..write('chargeCurrency: $chargeCurrency, ')
          ..write('isChargeCurrencyUnknown: $isChargeCurrencyUnknown, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('isAmountVariable: $isAmountVariable, ')
          ..write('amountToleranceBp: $amountToleranceBp, ')
          ..write('trialEndsOn: $trialEndsOn, ')
          ..write('trialAmountMinor: $trialAmountMinor, ')
          ..write('carefulMinor: $carefulMinor')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    seriesId,
    effectiveFrom,
    anchorDate,
    rrule,
    accountId,
    toAccountId,
    payeeId,
    chargeCurrency,
    isChargeCurrencyUnknown,
    amountMinor,
    isAmountVariable,
    amountToleranceBp,
    trialEndsOn,
    trialAmountMinor,
    carefulMinor,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeriesTermsRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.seriesId == this.seriesId &&
          other.effectiveFrom == this.effectiveFrom &&
          other.anchorDate == this.anchorDate &&
          other.rrule == this.rrule &&
          other.accountId == this.accountId &&
          other.toAccountId == this.toAccountId &&
          other.payeeId == this.payeeId &&
          other.chargeCurrency == this.chargeCurrency &&
          other.isChargeCurrencyUnknown == this.isChargeCurrencyUnknown &&
          other.amountMinor == this.amountMinor &&
          other.isAmountVariable == this.isAmountVariable &&
          other.amountToleranceBp == this.amountToleranceBp &&
          other.trialEndsOn == this.trialEndsOn &&
          other.trialAmountMinor == this.trialAmountMinor &&
          other.carefulMinor == this.carefulMinor);
}

class SeriesTermsTableCompanion extends UpdateCompanion<SeriesTermsRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> seriesId;
  final Value<Day> effectiveFrom;
  final Value<Day> anchorDate;
  final Value<String> rrule;
  final Value<String> accountId;
  final Value<String?> toAccountId;
  final Value<String?> payeeId;
  final Value<String> chargeCurrency;
  final Value<bool> isChargeCurrencyUnknown;
  final Value<int> amountMinor;
  final Value<bool> isAmountVariable;
  final Value<int> amountToleranceBp;
  final Value<Day?> trialEndsOn;
  final Value<int?> trialAmountMinor;
  final Value<int?> carefulMinor;
  final Value<int> rowid;
  const SeriesTermsTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.anchorDate = const Value.absent(),
    this.rrule = const Value.absent(),
    this.accountId = const Value.absent(),
    this.toAccountId = const Value.absent(),
    this.payeeId = const Value.absent(),
    this.chargeCurrency = const Value.absent(),
    this.isChargeCurrencyUnknown = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.isAmountVariable = const Value.absent(),
    this.amountToleranceBp = const Value.absent(),
    this.trialEndsOn = const Value.absent(),
    this.trialAmountMinor = const Value.absent(),
    this.carefulMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeriesTermsTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String seriesId,
    required Day effectiveFrom,
    required Day anchorDate,
    required String rrule,
    required String accountId,
    this.toAccountId = const Value.absent(),
    this.payeeId = const Value.absent(),
    required String chargeCurrency,
    required bool isChargeCurrencyUnknown,
    required int amountMinor,
    required bool isAmountVariable,
    required int amountToleranceBp,
    this.trialEndsOn = const Value.absent(),
    this.trialAmountMinor = const Value.absent(),
    this.carefulMinor = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       seriesId = Value(seriesId),
       effectiveFrom = Value(effectiveFrom),
       anchorDate = Value(anchorDate),
       rrule = Value(rrule),
       accountId = Value(accountId),
       chargeCurrency = Value(chargeCurrency),
       isChargeCurrencyUnknown = Value(isChargeCurrencyUnknown),
       amountMinor = Value(amountMinor),
       isAmountVariable = Value(isAmountVariable),
       amountToleranceBp = Value(amountToleranceBp);
  static Insertable<SeriesTermsRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? seriesId,
    Expression<String>? effectiveFrom,
    Expression<String>? anchorDate,
    Expression<String>? rrule,
    Expression<String>? accountId,
    Expression<String>? toAccountId,
    Expression<String>? payeeId,
    Expression<String>? chargeCurrency,
    Expression<bool>? isChargeCurrencyUnknown,
    Expression<int>? amountMinor,
    Expression<bool>? isAmountVariable,
    Expression<int>? amountToleranceBp,
    Expression<String>? trialEndsOn,
    Expression<int>? trialAmountMinor,
    Expression<int>? carefulMinor,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (seriesId != null) 'series_id': seriesId,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (anchorDate != null) 'anchor_date': anchorDate,
      if (rrule != null) 'rrule': rrule,
      if (accountId != null) 'account_id': accountId,
      if (toAccountId != null) 'to_account_id': toAccountId,
      if (payeeId != null) 'payee_id': payeeId,
      if (chargeCurrency != null) 'charge_currency': chargeCurrency,
      if (isChargeCurrencyUnknown != null)
        'is_charge_currency_unknown': isChargeCurrencyUnknown,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (isAmountVariable != null) 'is_amount_variable': isAmountVariable,
      if (amountToleranceBp != null) 'amount_tolerance_bp': amountToleranceBp,
      if (trialEndsOn != null) 'trial_ends_on': trialEndsOn,
      if (trialAmountMinor != null) 'trial_amount_minor': trialAmountMinor,
      if (carefulMinor != null) 'careful_minor': carefulMinor,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeriesTermsTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? seriesId,
    Value<Day>? effectiveFrom,
    Value<Day>? anchorDate,
    Value<String>? rrule,
    Value<String>? accountId,
    Value<String?>? toAccountId,
    Value<String?>? payeeId,
    Value<String>? chargeCurrency,
    Value<bool>? isChargeCurrencyUnknown,
    Value<int>? amountMinor,
    Value<bool>? isAmountVariable,
    Value<int>? amountToleranceBp,
    Value<Day?>? trialEndsOn,
    Value<int?>? trialAmountMinor,
    Value<int?>? carefulMinor,
    Value<int>? rowid,
  }) {
    return SeriesTermsTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      seriesId: seriesId ?? this.seriesId,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      anchorDate: anchorDate ?? this.anchorDate,
      rrule: rrule ?? this.rrule,
      accountId: accountId ?? this.accountId,
      toAccountId: toAccountId ?? this.toAccountId,
      payeeId: payeeId ?? this.payeeId,
      chargeCurrency: chargeCurrency ?? this.chargeCurrency,
      isChargeCurrencyUnknown:
          isChargeCurrencyUnknown ?? this.isChargeCurrencyUnknown,
      amountMinor: amountMinor ?? this.amountMinor,
      isAmountVariable: isAmountVariable ?? this.isAmountVariable,
      amountToleranceBp: amountToleranceBp ?? this.amountToleranceBp,
      trialEndsOn: trialEndsOn ?? this.trialEndsOn,
      trialAmountMinor: trialAmountMinor ?? this.trialAmountMinor,
      carefulMinor: carefulMinor ?? this.carefulMinor,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SeriesTermsTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SeriesTermsTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $SeriesTermsTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<String>(
        $SeriesTermsTableTable.$convertereffectiveFrom.toSql(
          effectiveFrom.value,
        ),
      );
    }
    if (anchorDate.present) {
      map['anchor_date'] = Variable<String>(
        $SeriesTermsTableTable.$converteranchorDate.toSql(anchorDate.value),
      );
    }
    if (rrule.present) {
      map['rrule'] = Variable<String>(rrule.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (toAccountId.present) {
      map['to_account_id'] = Variable<String>(toAccountId.value);
    }
    if (payeeId.present) {
      map['payee_id'] = Variable<String>(payeeId.value);
    }
    if (chargeCurrency.present) {
      map['charge_currency'] = Variable<String>(chargeCurrency.value);
    }
    if (isChargeCurrencyUnknown.present) {
      map['is_charge_currency_unknown'] = Variable<bool>(
        isChargeCurrencyUnknown.value,
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (isAmountVariable.present) {
      map['is_amount_variable'] = Variable<bool>(isAmountVariable.value);
    }
    if (amountToleranceBp.present) {
      map['amount_tolerance_bp'] = Variable<int>(amountToleranceBp.value);
    }
    if (trialEndsOn.present) {
      map['trial_ends_on'] = Variable<String>(
        $SeriesTermsTableTable.$convertertrialEndsOnn.toSql(trialEndsOn.value),
      );
    }
    if (trialAmountMinor.present) {
      map['trial_amount_minor'] = Variable<int>(trialAmountMinor.value);
    }
    if (carefulMinor.present) {
      map['careful_minor'] = Variable<int>(carefulMinor.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeriesTermsTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('seriesId: $seriesId, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('rrule: $rrule, ')
          ..write('accountId: $accountId, ')
          ..write('toAccountId: $toAccountId, ')
          ..write('payeeId: $payeeId, ')
          ..write('chargeCurrency: $chargeCurrency, ')
          ..write('isChargeCurrencyUnknown: $isChargeCurrencyUnknown, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('isAmountVariable: $isAmountVariable, ')
          ..write('amountToleranceBp: $amountToleranceBp, ')
          ..write('trialEndsOn: $trialEndsOn, ')
          ..write('trialAmountMinor: $trialAmountMinor, ')
          ..write('carefulMinor: $carefulMinor, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OccurrenceTableTable extends OccurrenceTable
    with TableInfo<$OccurrenceTableTable, OccurrenceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OccurrenceTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($OccurrenceTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($OccurrenceTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($OccurrenceTableTable.$converterdeletedAtn);
  static const VerificationMeta _seriesIdMeta = const VerificationMeta(
    'seriesId',
  );
  @override
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
    'series_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES series (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> dueOn =
      GeneratedColumn<String>(
        'due_on',
        aliasedName,
        false,
        check: () => isDay(dueOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($OccurrenceTableTable.$converterdueOn);
  @override
  late final GeneratedColumnWithTypeConverter<OccurrenceDecision, String>
  decision = GeneratedColumn<String>(
    'decision',
    aliasedName,
    false,
    check: () => decision.isIn(const ['skipped', 'matched', 'settled']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<OccurrenceDecision>($OccurrenceTableTable.$converterdecision);
  static const VerificationMeta _matchedTransactionIdMeta =
      const VerificationMeta('matchedTransactionId');
  @override
  late final GeneratedColumn<String> matchedTransactionId =
      GeneratedColumn<String>(
        'matched_transaction_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES "transaction" (id)',
        ),
      );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    seriesId,
    dueOn,
    decision,
    matchedTransactionId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'occurrence';
  @override
  VerificationContext validateIntegrity(
    Insertable<OccurrenceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('series_id')) {
      context.handle(
        _seriesIdMeta,
        seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta),
      );
    } else if (isInserting) {
      context.missing(_seriesIdMeta);
    }
    if (data.containsKey('matched_transaction_id')) {
      context.handle(
        _matchedTransactionIdMeta,
        matchedTransactionId.isAcceptableOrUnknown(
          data['matched_transaction_id']!,
          _matchedTransactionIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {seriesId, dueOn},
  ];
  @override
  OccurrenceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OccurrenceRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $OccurrenceTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $OccurrenceTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $OccurrenceTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      seriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series_id'],
      )!,
      dueOn: $OccurrenceTableTable.$converterdueOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}due_on'],
        )!,
      ),
      decision: $OccurrenceTableTable.$converterdecision.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}decision'],
        )!,
      ),
      matchedTransactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}matched_transaction_id'],
      ),
    );
  }

  @override
  $OccurrenceTableTable createAlias(String alias) {
    return $OccurrenceTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $converterdueOn = const DayConverter();
  static TypeConverter<OccurrenceDecision, String> $converterdecision =
      const EnumConverter(OccurrenceDecision.values);
  @override
  bool get isStrict => true;
}

class OccurrenceRow extends DataClass implements Insertable<OccurrenceRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String seriesId;
  final Day dueOn;
  final OccurrenceDecision decision;

  /// Null for a date that is skipped.
  final String? matchedTransactionId;
  const OccurrenceRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.seriesId,
    required this.dueOn,
    required this.decision,
    this.matchedTransactionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $OccurrenceTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $OccurrenceTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $OccurrenceTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['series_id'] = Variable<String>(seriesId);
    {
      map['due_on'] = Variable<String>(
        $OccurrenceTableTable.$converterdueOn.toSql(dueOn),
      );
    }
    {
      map['decision'] = Variable<String>(
        $OccurrenceTableTable.$converterdecision.toSql(decision),
      );
    }
    if (!nullToAbsent || matchedTransactionId != null) {
      map['matched_transaction_id'] = Variable<String>(matchedTransactionId);
    }
    return map;
  }

  OccurrenceTableCompanion toCompanion(bool nullToAbsent) {
    return OccurrenceTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      seriesId: Value(seriesId),
      dueOn: Value(dueOn),
      decision: Value(decision),
      matchedTransactionId: matchedTransactionId == null && nullToAbsent
          ? const Value.absent()
          : Value(matchedTransactionId),
    );
  }

  factory OccurrenceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OccurrenceRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      seriesId: serializer.fromJson<String>(json['seriesId']),
      dueOn: serializer.fromJson<Day>(json['dueOn']),
      decision: serializer.fromJson<OccurrenceDecision>(json['decision']),
      matchedTransactionId: serializer.fromJson<String?>(
        json['matchedTransactionId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'seriesId': serializer.toJson<String>(seriesId),
      'dueOn': serializer.toJson<Day>(dueOn),
      'decision': serializer.toJson<OccurrenceDecision>(decision),
      'matchedTransactionId': serializer.toJson<String?>(matchedTransactionId),
    };
  }

  OccurrenceRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? seriesId,
    Day? dueOn,
    OccurrenceDecision? decision,
    Value<String?> matchedTransactionId = const Value.absent(),
  }) => OccurrenceRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    seriesId: seriesId ?? this.seriesId,
    dueOn: dueOn ?? this.dueOn,
    decision: decision ?? this.decision,
    matchedTransactionId: matchedTransactionId.present
        ? matchedTransactionId.value
        : this.matchedTransactionId,
  );
  OccurrenceRow copyWithCompanion(OccurrenceTableCompanion data) {
    return OccurrenceRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      dueOn: data.dueOn.present ? data.dueOn.value : this.dueOn,
      decision: data.decision.present ? data.decision.value : this.decision,
      matchedTransactionId: data.matchedTransactionId.present
          ? data.matchedTransactionId.value
          : this.matchedTransactionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OccurrenceRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('seriesId: $seriesId, ')
          ..write('dueOn: $dueOn, ')
          ..write('decision: $decision, ')
          ..write('matchedTransactionId: $matchedTransactionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    seriesId,
    dueOn,
    decision,
    matchedTransactionId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OccurrenceRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.seriesId == this.seriesId &&
          other.dueOn == this.dueOn &&
          other.decision == this.decision &&
          other.matchedTransactionId == this.matchedTransactionId);
}

class OccurrenceTableCompanion extends UpdateCompanion<OccurrenceRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> seriesId;
  final Value<Day> dueOn;
  final Value<OccurrenceDecision> decision;
  final Value<String?> matchedTransactionId;
  final Value<int> rowid;
  const OccurrenceTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.dueOn = const Value.absent(),
    this.decision = const Value.absent(),
    this.matchedTransactionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OccurrenceTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String seriesId,
    required Day dueOn,
    required OccurrenceDecision decision,
    this.matchedTransactionId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       seriesId = Value(seriesId),
       dueOn = Value(dueOn),
       decision = Value(decision);
  static Insertable<OccurrenceRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? seriesId,
    Expression<String>? dueOn,
    Expression<String>? decision,
    Expression<String>? matchedTransactionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (seriesId != null) 'series_id': seriesId,
      if (dueOn != null) 'due_on': dueOn,
      if (decision != null) 'decision': decision,
      if (matchedTransactionId != null)
        'matched_transaction_id': matchedTransactionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OccurrenceTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? seriesId,
    Value<Day>? dueOn,
    Value<OccurrenceDecision>? decision,
    Value<String?>? matchedTransactionId,
    Value<int>? rowid,
  }) {
    return OccurrenceTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      seriesId: seriesId ?? this.seriesId,
      dueOn: dueOn ?? this.dueOn,
      decision: decision ?? this.decision,
      matchedTransactionId: matchedTransactionId ?? this.matchedTransactionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $OccurrenceTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $OccurrenceTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $OccurrenceTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (dueOn.present) {
      map['due_on'] = Variable<String>(
        $OccurrenceTableTable.$converterdueOn.toSql(dueOn.value),
      );
    }
    if (decision.present) {
      map['decision'] = Variable<String>(
        $OccurrenceTableTable.$converterdecision.toSql(decision.value),
      );
    }
    if (matchedTransactionId.present) {
      map['matched_transaction_id'] = Variable<String>(
        matchedTransactionId.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OccurrenceTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('seriesId: $seriesId, ')
          ..write('dueOn: $dueOn, ')
          ..write('decision: $decision, ')
          ..write('matchedTransactionId: $matchedTransactionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeriesRefusalTableTable extends SeriesRefusalTable
    with TableInfo<$SeriesRefusalTableTable, SeriesRefusalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeriesRefusalTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SeriesRefusalTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SeriesRefusalTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SeriesRefusalTableTable.$converterdeletedAtn);
  static const VerificationMeta _seriesIdMeta = const VerificationMeta(
    'seriesId',
  );
  @override
  late final GeneratedColumn<String> seriesId = GeneratedColumn<String>(
    'series_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES series (id)',
    ),
  );
  static const VerificationMeta _transactionIdMeta = const VerificationMeta(
    'transactionId',
  );
  @override
  late final GeneratedColumn<String> transactionId = GeneratedColumn<String>(
    'transaction_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    seriesId,
    transactionId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'series_refusal';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeriesRefusalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('series_id')) {
      context.handle(
        _seriesIdMeta,
        seriesId.isAcceptableOrUnknown(data['series_id']!, _seriesIdMeta),
      );
    } else if (isInserting) {
      context.missing(_seriesIdMeta);
    }
    if (data.containsKey('transaction_id')) {
      context.handle(
        _transactionIdMeta,
        transactionId.isAcceptableOrUnknown(
          data['transaction_id']!,
          _transactionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transactionIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {seriesId, transactionId},
  ];
  @override
  SeriesRefusalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeriesRefusalRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $SeriesRefusalTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SeriesRefusalTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $SeriesRefusalTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      seriesId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series_id'],
      )!,
      transactionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transaction_id'],
      )!,
    );
  }

  @override
  $SeriesRefusalTableTable createAlias(String alias) {
    return $SeriesRefusalTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class SeriesRefusalRow extends DataClass
    implements Insertable<SeriesRefusalRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String seriesId;
  final String transactionId;
  const SeriesRefusalRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.seriesId,
    required this.transactionId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $SeriesRefusalTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SeriesRefusalTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $SeriesRefusalTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['series_id'] = Variable<String>(seriesId);
    map['transaction_id'] = Variable<String>(transactionId);
    return map;
  }

  SeriesRefusalTableCompanion toCompanion(bool nullToAbsent) {
    return SeriesRefusalTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      seriesId: Value(seriesId),
      transactionId: Value(transactionId),
    );
  }

  factory SeriesRefusalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeriesRefusalRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      seriesId: serializer.fromJson<String>(json['seriesId']),
      transactionId: serializer.fromJson<String>(json['transactionId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'seriesId': serializer.toJson<String>(seriesId),
      'transactionId': serializer.toJson<String>(transactionId),
    };
  }

  SeriesRefusalRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? seriesId,
    String? transactionId,
  }) => SeriesRefusalRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    seriesId: seriesId ?? this.seriesId,
    transactionId: transactionId ?? this.transactionId,
  );
  SeriesRefusalRow copyWithCompanion(SeriesRefusalTableCompanion data) {
    return SeriesRefusalRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      seriesId: data.seriesId.present ? data.seriesId.value : this.seriesId,
      transactionId: data.transactionId.present
          ? data.transactionId.value
          : this.transactionId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeriesRefusalRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('seriesId: $seriesId, ')
          ..write('transactionId: $transactionId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    seriesId,
    transactionId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeriesRefusalRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.seriesId == this.seriesId &&
          other.transactionId == this.transactionId);
}

class SeriesRefusalTableCompanion extends UpdateCompanion<SeriesRefusalRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> seriesId;
  final Value<String> transactionId;
  final Value<int> rowid;
  const SeriesRefusalTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.seriesId = const Value.absent(),
    this.transactionId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeriesRefusalTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String seriesId,
    required String transactionId,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       seriesId = Value(seriesId),
       transactionId = Value(transactionId);
  static Insertable<SeriesRefusalRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? seriesId,
    Expression<String>? transactionId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (seriesId != null) 'series_id': seriesId,
      if (transactionId != null) 'transaction_id': transactionId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeriesRefusalTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? seriesId,
    Value<String>? transactionId,
    Value<int>? rowid,
  }) {
    return SeriesRefusalTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      seriesId: seriesId ?? this.seriesId,
      transactionId: transactionId ?? this.transactionId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SeriesRefusalTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SeriesRefusalTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $SeriesRefusalTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (seriesId.present) {
      map['series_id'] = Variable<String>(seriesId.value);
    }
    if (transactionId.present) {
      map['transaction_id'] = Variable<String>(transactionId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeriesRefusalTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('seriesId: $seriesId, ')
          ..write('transactionId: $transactionId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DeclinedTransferTableTable extends DeclinedTransferTable
    with TableInfo<$DeclinedTransferTableTable, DeclinedTransferRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeclinedTransferTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $DeclinedTransferTableTable.$convertercreatedAt,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $DeclinedTransferTableTable.$converterupdatedAt,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $DeclinedTransferTableTable.$converterdeletedAtn,
      );
  static const VerificationMeta _outgoingIdMeta = const VerificationMeta(
    'outgoingId',
  );
  @override
  late final GeneratedColumn<String> outgoingId = GeneratedColumn<String>(
    'outgoing_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  static const VerificationMeta _incomingIdMeta = const VerificationMeta(
    'incomingId',
  );
  @override
  late final GeneratedColumn<String> incomingId = GeneratedColumn<String>(
    'incoming_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "transaction" (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    outgoingId,
    incomingId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'declined_transfer';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeclinedTransferRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('outgoing_id')) {
      context.handle(
        _outgoingIdMeta,
        outgoingId.isAcceptableOrUnknown(data['outgoing_id']!, _outgoingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_outgoingIdMeta);
    }
    if (data.containsKey('incoming_id')) {
      context.handle(
        _incomingIdMeta,
        incomingId.isAcceptableOrUnknown(data['incoming_id']!, _incomingIdMeta),
      );
    } else if (isInserting) {
      context.missing(_incomingIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {outgoingId, incomingId},
  ];
  @override
  DeclinedTransferRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeclinedTransferRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $DeclinedTransferTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $DeclinedTransferTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $DeclinedTransferTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      outgoingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outgoing_id'],
      )!,
      incomingId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}incoming_id'],
      )!,
    );
  }

  @override
  $DeclinedTransferTableTable createAlias(String alias) {
    return $DeclinedTransferTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  @override
  bool get isStrict => true;
}

class DeclinedTransferRow extends DataClass
    implements Insertable<DeclinedTransferRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String outgoingId;
  final String incomingId;
  const DeclinedTransferRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.outgoingId,
    required this.incomingId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $DeclinedTransferTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $DeclinedTransferTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $DeclinedTransferTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['outgoing_id'] = Variable<String>(outgoingId);
    map['incoming_id'] = Variable<String>(incomingId);
    return map;
  }

  DeclinedTransferTableCompanion toCompanion(bool nullToAbsent) {
    return DeclinedTransferTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      outgoingId: Value(outgoingId),
      incomingId: Value(incomingId),
    );
  }

  factory DeclinedTransferRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeclinedTransferRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      outgoingId: serializer.fromJson<String>(json['outgoingId']),
      incomingId: serializer.fromJson<String>(json['incomingId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'outgoingId': serializer.toJson<String>(outgoingId),
      'incomingId': serializer.toJson<String>(incomingId),
    };
  }

  DeclinedTransferRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? outgoingId,
    String? incomingId,
  }) => DeclinedTransferRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    outgoingId: outgoingId ?? this.outgoingId,
    incomingId: incomingId ?? this.incomingId,
  );
  DeclinedTransferRow copyWithCompanion(DeclinedTransferTableCompanion data) {
    return DeclinedTransferRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      outgoingId: data.outgoingId.present
          ? data.outgoingId.value
          : this.outgoingId,
      incomingId: data.incomingId.present
          ? data.incomingId.value
          : this.incomingId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeclinedTransferRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('outgoingId: $outgoingId, ')
          ..write('incomingId: $incomingId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    outgoingId,
    incomingId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeclinedTransferRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.outgoingId == this.outgoingId &&
          other.incomingId == this.incomingId);
}

class DeclinedTransferTableCompanion
    extends UpdateCompanion<DeclinedTransferRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> outgoingId;
  final Value<String> incomingId;
  final Value<int> rowid;
  const DeclinedTransferTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.outgoingId = const Value.absent(),
    this.incomingId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DeclinedTransferTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String outgoingId,
    required String incomingId,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       outgoingId = Value(outgoingId),
       incomingId = Value(incomingId);
  static Insertable<DeclinedTransferRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? outgoingId,
    Expression<String>? incomingId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (outgoingId != null) 'outgoing_id': outgoingId,
      if (incomingId != null) 'incoming_id': incomingId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DeclinedTransferTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? outgoingId,
    Value<String>? incomingId,
    Value<int>? rowid,
  }) {
    return DeclinedTransferTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      outgoingId: outgoingId ?? this.outgoingId,
      incomingId: incomingId ?? this.incomingId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $DeclinedTransferTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $DeclinedTransferTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $DeclinedTransferTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (outgoingId.present) {
      map['outgoing_id'] = Variable<String>(outgoingId.value);
    }
    if (incomingId.present) {
      map['incoming_id'] = Variable<String>(incomingId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeclinedTransferTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('outgoingId: $outgoingId, ')
          ..write('incomingId: $incomingId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KeptAmountTableTable extends KeptAmountTable
    with TableInfo<$KeptAmountTableTable, KeptAmountRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KeptAmountTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($KeptAmountTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($KeptAmountTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($KeptAmountTableTable.$converterdeletedAtn);
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES account (id)',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> expiredOn =
      GeneratedColumn<String>(
        'expired_on',
        aliasedName,
        false,
        check: () => isDay(expiredOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($KeptAmountTableTable.$converterexpiredOn);
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> keptOn =
      GeneratedColumn<String>(
        'kept_on',
        aliasedName,
        false,
        check: () => isDay(keptOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($KeptAmountTableTable.$converterkeptOn);
  static const VerificationMeta _amountMinorMeta = const VerificationMeta(
    'amountMinor',
  );
  @override
  late final GeneratedColumn<int> amountMinor = GeneratedColumn<int>(
    'amount_minor',
    aliasedName,
    false,
    check: () => ComparableExpr(amountMinor).isBiggerThanValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> untilOn =
      GeneratedColumn<String>(
        'until_on',
        aliasedName,
        false,
        check: () => isDay(untilOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($KeptAmountTableTable.$converteruntilOn);
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    accountId,
    expiredOn,
    keptOn,
    amountMinor,
    untilOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kept_amount';
  @override
  VerificationContext validateIntegrity(
    Insertable<KeptAmountRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    } else if (isInserting) {
      context.missing(_accountIdMeta);
    }
    if (data.containsKey('amount_minor')) {
      context.handle(
        _amountMinorMeta,
        amountMinor.isAcceptableOrUnknown(
          data['amount_minor']!,
          _amountMinorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_amountMinorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  KeptAmountRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KeptAmountRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $KeptAmountTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $KeptAmountTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $KeptAmountTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      )!,
      expiredOn: $KeptAmountTableTable.$converterexpiredOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}expired_on'],
        )!,
      ),
      keptOn: $KeptAmountTableTable.$converterkeptOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kept_on'],
        )!,
      ),
      amountMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount_minor'],
      )!,
      untilOn: $KeptAmountTableTable.$converteruntilOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}until_on'],
        )!,
      ),
    );
  }

  @override
  $KeptAmountTableTable createAlias(String alias) {
    return $KeptAmountTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $converterexpiredOn = const DayConverter();
  static TypeConverter<Day, String> $converterkeptOn = const DayConverter();
  static TypeConverter<Day, String> $converteruntilOn = const DayConverter();
  @override
  bool get isStrict => true;
}

class KeptAmountRow extends DataClass implements Insertable<KeptAmountRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String accountId;
  final Day expiredOn;
  final Day keptOn;
  final int amountMinor;
  final Day untilOn;
  const KeptAmountRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.accountId,
    required this.expiredOn,
    required this.keptOn,
    required this.amountMinor,
    required this.untilOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $KeptAmountTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $KeptAmountTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $KeptAmountTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['account_id'] = Variable<String>(accountId);
    {
      map['expired_on'] = Variable<String>(
        $KeptAmountTableTable.$converterexpiredOn.toSql(expiredOn),
      );
    }
    {
      map['kept_on'] = Variable<String>(
        $KeptAmountTableTable.$converterkeptOn.toSql(keptOn),
      );
    }
    map['amount_minor'] = Variable<int>(amountMinor);
    {
      map['until_on'] = Variable<String>(
        $KeptAmountTableTable.$converteruntilOn.toSql(untilOn),
      );
    }
    return map;
  }

  KeptAmountTableCompanion toCompanion(bool nullToAbsent) {
    return KeptAmountTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      accountId: Value(accountId),
      expiredOn: Value(expiredOn),
      keptOn: Value(keptOn),
      amountMinor: Value(amountMinor),
      untilOn: Value(untilOn),
    );
  }

  factory KeptAmountRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KeptAmountRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      accountId: serializer.fromJson<String>(json['accountId']),
      expiredOn: serializer.fromJson<Day>(json['expiredOn']),
      keptOn: serializer.fromJson<Day>(json['keptOn']),
      amountMinor: serializer.fromJson<int>(json['amountMinor']),
      untilOn: serializer.fromJson<Day>(json['untilOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'accountId': serializer.toJson<String>(accountId),
      'expiredOn': serializer.toJson<Day>(expiredOn),
      'keptOn': serializer.toJson<Day>(keptOn),
      'amountMinor': serializer.toJson<int>(amountMinor),
      'untilOn': serializer.toJson<Day>(untilOn),
    };
  }

  KeptAmountRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? accountId,
    Day? expiredOn,
    Day? keptOn,
    int? amountMinor,
    Day? untilOn,
  }) => KeptAmountRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    accountId: accountId ?? this.accountId,
    expiredOn: expiredOn ?? this.expiredOn,
    keptOn: keptOn ?? this.keptOn,
    amountMinor: amountMinor ?? this.amountMinor,
    untilOn: untilOn ?? this.untilOn,
  );
  KeptAmountRow copyWithCompanion(KeptAmountTableCompanion data) {
    return KeptAmountRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
      expiredOn: data.expiredOn.present ? data.expiredOn.value : this.expiredOn,
      keptOn: data.keptOn.present ? data.keptOn.value : this.keptOn,
      amountMinor: data.amountMinor.present
          ? data.amountMinor.value
          : this.amountMinor,
      untilOn: data.untilOn.present ? data.untilOn.value : this.untilOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KeptAmountRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('accountId: $accountId, ')
          ..write('expiredOn: $expiredOn, ')
          ..write('keptOn: $keptOn, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('untilOn: $untilOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    accountId,
    expiredOn,
    keptOn,
    amountMinor,
    untilOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeptAmountRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.accountId == this.accountId &&
          other.expiredOn == this.expiredOn &&
          other.keptOn == this.keptOn &&
          other.amountMinor == this.amountMinor &&
          other.untilOn == this.untilOn);
}

class KeptAmountTableCompanion extends UpdateCompanion<KeptAmountRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> accountId;
  final Value<Day> expiredOn;
  final Value<Day> keptOn;
  final Value<int> amountMinor;
  final Value<Day> untilOn;
  final Value<int> rowid;
  const KeptAmountTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.accountId = const Value.absent(),
    this.expiredOn = const Value.absent(),
    this.keptOn = const Value.absent(),
    this.amountMinor = const Value.absent(),
    this.untilOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KeptAmountTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String accountId,
    required Day expiredOn,
    required Day keptOn,
    required int amountMinor,
    required Day untilOn,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       accountId = Value(accountId),
       expiredOn = Value(expiredOn),
       keptOn = Value(keptOn),
       amountMinor = Value(amountMinor),
       untilOn = Value(untilOn);
  static Insertable<KeptAmountRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? accountId,
    Expression<String>? expiredOn,
    Expression<String>? keptOn,
    Expression<int>? amountMinor,
    Expression<String>? untilOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (accountId != null) 'account_id': accountId,
      if (expiredOn != null) 'expired_on': expiredOn,
      if (keptOn != null) 'kept_on': keptOn,
      if (amountMinor != null) 'amount_minor': amountMinor,
      if (untilOn != null) 'until_on': untilOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KeptAmountTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? accountId,
    Value<Day>? expiredOn,
    Value<Day>? keptOn,
    Value<int>? amountMinor,
    Value<Day>? untilOn,
    Value<int>? rowid,
  }) {
    return KeptAmountTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      accountId: accountId ?? this.accountId,
      expiredOn: expiredOn ?? this.expiredOn,
      keptOn: keptOn ?? this.keptOn,
      amountMinor: amountMinor ?? this.amountMinor,
      untilOn: untilOn ?? this.untilOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $KeptAmountTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $KeptAmountTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $KeptAmountTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    if (expiredOn.present) {
      map['expired_on'] = Variable<String>(
        $KeptAmountTableTable.$converterexpiredOn.toSql(expiredOn.value),
      );
    }
    if (keptOn.present) {
      map['kept_on'] = Variable<String>(
        $KeptAmountTableTable.$converterkeptOn.toSql(keptOn.value),
      );
    }
    if (amountMinor.present) {
      map['amount_minor'] = Variable<int>(amountMinor.value);
    }
    if (untilOn.present) {
      map['until_on'] = Variable<String>(
        $KeptAmountTableTable.$converteruntilOn.toSql(untilOn.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KeptAmountTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('accountId: $accountId, ')
          ..write('expiredOn: $expiredOn, ')
          ..write('keptOn: $keptOn, ')
          ..write('amountMinor: $amountMinor, ')
          ..write('untilOn: $untilOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SnoozeTableTable extends SnoozeTable
    with TableInfo<$SnoozeTableTable, SnoozeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SnoozeTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SnoozeTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SnoozeTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SnoozeTableTable.$converterdeletedAtn);
  static const VerificationMeta _targetTypeMeta = const VerificationMeta(
    'targetType',
  );
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
    'target_type',
    aliasedName,
    false,
    check: () => targetType.isIn(const [
      'occurrence',
      'series',
      'suggestion',
      'rating',
      'cash_count',
      'last_day',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> untilOn =
      GeneratedColumn<String>(
        'until_on',
        aliasedName,
        false,
        check: () => isDay(untilOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($SnoozeTableTable.$converteruntilOn);
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    targetType,
    targetId,
    untilOn,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'snooze';
  @override
  VerificationContext validateIntegrity(
    Insertable<SnoozeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('target_type')) {
      context.handle(
        _targetTypeMeta,
        targetType.isAcceptableOrUnknown(data['target_type']!, _targetTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {targetType, targetId},
  ];
  @override
  SnoozeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SnoozeRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $SnoozeTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SnoozeTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $SnoozeTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      targetType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_type'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      untilOn: $SnoozeTableTable.$converteruntilOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}until_on'],
        )!,
      ),
    );
  }

  @override
  $SnoozeTableTable createAlias(String alias) {
    return $SnoozeTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $converteruntilOn = const DayConverter();
  @override
  bool get isStrict => true;
}

class SnoozeRow extends DataClass implements Insertable<SnoozeRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String targetType;

  /// A date of a series is named by both: `<series>/2026-03-10`. So is the
  /// last day of money of an account.
  final String targetId;
  final Day untilOn;
  const SnoozeRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.targetType,
    required this.targetId,
    required this.untilOn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $SnoozeTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SnoozeTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $SnoozeTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['target_type'] = Variable<String>(targetType);
    map['target_id'] = Variable<String>(targetId);
    {
      map['until_on'] = Variable<String>(
        $SnoozeTableTable.$converteruntilOn.toSql(untilOn),
      );
    }
    return map;
  }

  SnoozeTableCompanion toCompanion(bool nullToAbsent) {
    return SnoozeTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      targetType: Value(targetType),
      targetId: Value(targetId),
      untilOn: Value(untilOn),
    );
  }

  factory SnoozeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SnoozeRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      targetType: serializer.fromJson<String>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      untilOn: serializer.fromJson<Day>(json['untilOn']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'targetType': serializer.toJson<String>(targetType),
      'targetId': serializer.toJson<String>(targetId),
      'untilOn': serializer.toJson<Day>(untilOn),
    };
  }

  SnoozeRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? targetType,
    String? targetId,
    Day? untilOn,
  }) => SnoozeRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    targetType: targetType ?? this.targetType,
    targetId: targetId ?? this.targetId,
    untilOn: untilOn ?? this.untilOn,
  );
  SnoozeRow copyWithCompanion(SnoozeTableCompanion data) {
    return SnoozeRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      targetType: data.targetType.present
          ? data.targetType.value
          : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      untilOn: data.untilOn.present ? data.untilOn.value : this.untilOn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SnoozeRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('untilOn: $untilOn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    targetType,
    targetId,
    untilOn,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SnoozeRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId &&
          other.untilOn == this.untilOn);
}

class SnoozeTableCompanion extends UpdateCompanion<SnoozeRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> targetType;
  final Value<String> targetId;
  final Value<Day> untilOn;
  final Value<int> rowid;
  const SnoozeTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.untilOn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SnoozeTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String targetType,
    required String targetId,
    required Day untilOn,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       targetType = Value(targetType),
       targetId = Value(targetId),
       untilOn = Value(untilOn);
  static Insertable<SnoozeRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<String>? untilOn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (untilOn != null) 'until_on': untilOn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SnoozeTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? targetType,
    Value<String>? targetId,
    Value<Day>? untilOn,
    Value<int>? rowid,
  }) {
    return SnoozeTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      untilOn: untilOn ?? this.untilOn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SnoozeTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SnoozeTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $SnoozeTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (untilOn.present) {
      map['until_on'] = Variable<String>(
        $SnoozeTableTable.$converteruntilOn.toSql(untilOn.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SnoozeTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('untilOn: $untilOn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduledNotificationTableTable extends ScheduledNotificationTable
    with TableInfo<$ScheduledNotificationTableTable, ScheduledNotificationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledNotificationTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _platformIdMeta = const VerificationMeta(
    'platformId',
  );
  @override
  late final GeneratedColumn<int> platformId = GeneratedColumn<int>(
    'platform_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _notificationKindMeta = const VerificationMeta(
    'notificationKind',
  );
  @override
  late final GeneratedColumn<String> notificationKind = GeneratedColumn<String>(
    'notification_kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetTypeMeta = const VerificationMeta(
    'targetType',
  );
  @override
  late final GeneratedColumn<String> targetType = GeneratedColumn<String>(
    'target_type',
    aliasedName,
    false,
    check: () =>
        targetType.isIn(const ['series', 'budget_line', 'pocket', 'account']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> aboutOn =
      GeneratedColumn<String>(
        'about_on',
        aliasedName,
        false,
        check: () => isDay(aboutOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($ScheduledNotificationTableTable.$converteraboutOn);
  static const VerificationMeta _stepMeta = const VerificationMeta('step');
  @override
  late final GeneratedColumn<String> step = GeneratedColumn<String>(
    'step',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> fireAt =
      GeneratedColumn<int>(
        'fire_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>(
        $ScheduledNotificationTableTable.$converterfireAt,
      );
  @override
  late final GeneratedColumnWithTypeConverter<PlannedState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        check: () =>
            state.isIn(const ['scheduled', 'delivered', 'opened', 'missed']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PlannedState>(
        $ScheduledNotificationTableTable.$converterstate,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> checkedAt =
      GeneratedColumn<int>(
        'checked_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $ScheduledNotificationTableTable.$convertercheckedAtn,
      );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> acknowledgedAt =
      GeneratedColumn<int>(
        'acknowledged_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>(
        $ScheduledNotificationTableTable.$converteracknowledgedAtn,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    platformId,
    notificationKind,
    targetType,
    targetId,
    aboutOn,
    step,
    fireAt,
    state,
    checkedAt,
    acknowledgedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_notification';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledNotificationRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('platform_id')) {
      context.handle(
        _platformIdMeta,
        platformId.isAcceptableOrUnknown(data['platform_id']!, _platformIdMeta),
      );
    } else if (isInserting) {
      context.missing(_platformIdMeta);
    }
    if (data.containsKey('notification_kind')) {
      context.handle(
        _notificationKindMeta,
        notificationKind.isAcceptableOrUnknown(
          data['notification_kind']!,
          _notificationKindMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_notificationKindMeta);
    }
    if (data.containsKey('target_type')) {
      context.handle(
        _targetTypeMeta,
        targetType.isAcceptableOrUnknown(data['target_type']!, _targetTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_targetTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('step')) {
      context.handle(
        _stepMeta,
        step.isAcceptableOrUnknown(data['step']!, _stepMeta),
      );
    } else if (isInserting) {
      context.missing(_stepMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {notificationKind, targetType, targetId, aboutOn, step},
  ];
  @override
  ScheduledNotificationRow map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledNotificationRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      platformId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}platform_id'],
      )!,
      notificationKind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notification_kind'],
      )!,
      targetType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_type'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      aboutOn: $ScheduledNotificationTableTable.$converteraboutOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}about_on'],
        )!,
      ),
      step: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}step'],
      )!,
      fireAt: $ScheduledNotificationTableTable.$converterfireAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}fire_at'],
        )!,
      ),
      state: $ScheduledNotificationTableTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      checkedAt: $ScheduledNotificationTableTable.$convertercheckedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}checked_at'],
        ),
      ),
      acknowledgedAt: $ScheduledNotificationTableTable.$converteracknowledgedAtn
          .fromSql(
            attachedDatabase.typeMapping.read(
              DriftSqlType.int,
              data['${effectivePrefix}acknowledged_at'],
            ),
          ),
    );
  }

  @override
  $ScheduledNotificationTableTable createAlias(String alias) {
    return $ScheduledNotificationTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Day, String> $converteraboutOn = const DayConverter();
  static TypeConverter<DateTime, int> $converterfireAt =
      const InstantConverter();
  static TypeConverter<PlannedState, String> $converterstate =
      const EnumConverter(PlannedState.values);
  static TypeConverter<DateTime, int> $convertercheckedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $convertercheckedAtn =
      NullAwareTypeConverter.wrap($convertercheckedAt);
  static TypeConverter<DateTime, int> $converteracknowledgedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converteracknowledgedAtn =
      NullAwareTypeConverter.wrap($converteracknowledgedAt);
  @override
  bool get isStrict => true;
}

class ScheduledNotificationRow extends DataClass
    implements Insertable<ScheduledNotificationRow> {
  final String id;

  /// The number the phone knows it by.
  final int platformId;
  final String notificationKind;
  final String targetType;
  final String targetId;
  final Day aboutOn;
  final String step;
  final DateTime fireAt;
  final PlannedState state;
  final DateTime? checkedAt;
  final DateTime? acknowledgedAt;
  const ScheduledNotificationRow({
    required this.id,
    required this.platformId,
    required this.notificationKind,
    required this.targetType,
    required this.targetId,
    required this.aboutOn,
    required this.step,
    required this.fireAt,
    required this.state,
    this.checkedAt,
    this.acknowledgedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['platform_id'] = Variable<int>(platformId);
    map['notification_kind'] = Variable<String>(notificationKind);
    map['target_type'] = Variable<String>(targetType);
    map['target_id'] = Variable<String>(targetId);
    {
      map['about_on'] = Variable<String>(
        $ScheduledNotificationTableTable.$converteraboutOn.toSql(aboutOn),
      );
    }
    map['step'] = Variable<String>(step);
    {
      map['fire_at'] = Variable<int>(
        $ScheduledNotificationTableTable.$converterfireAt.toSql(fireAt),
      );
    }
    {
      map['state'] = Variable<String>(
        $ScheduledNotificationTableTable.$converterstate.toSql(state),
      );
    }
    if (!nullToAbsent || checkedAt != null) {
      map['checked_at'] = Variable<int>(
        $ScheduledNotificationTableTable.$convertercheckedAtn.toSql(checkedAt),
      );
    }
    if (!nullToAbsent || acknowledgedAt != null) {
      map['acknowledged_at'] = Variable<int>(
        $ScheduledNotificationTableTable.$converteracknowledgedAtn.toSql(
          acknowledgedAt,
        ),
      );
    }
    return map;
  }

  ScheduledNotificationTableCompanion toCompanion(bool nullToAbsent) {
    return ScheduledNotificationTableCompanion(
      id: Value(id),
      platformId: Value(platformId),
      notificationKind: Value(notificationKind),
      targetType: Value(targetType),
      targetId: Value(targetId),
      aboutOn: Value(aboutOn),
      step: Value(step),
      fireAt: Value(fireAt),
      state: Value(state),
      checkedAt: checkedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkedAt),
      acknowledgedAt: acknowledgedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(acknowledgedAt),
    );
  }

  factory ScheduledNotificationRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledNotificationRow(
      id: serializer.fromJson<String>(json['id']),
      platformId: serializer.fromJson<int>(json['platformId']),
      notificationKind: serializer.fromJson<String>(json['notificationKind']),
      targetType: serializer.fromJson<String>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      aboutOn: serializer.fromJson<Day>(json['aboutOn']),
      step: serializer.fromJson<String>(json['step']),
      fireAt: serializer.fromJson<DateTime>(json['fireAt']),
      state: serializer.fromJson<PlannedState>(json['state']),
      checkedAt: serializer.fromJson<DateTime?>(json['checkedAt']),
      acknowledgedAt: serializer.fromJson<DateTime?>(json['acknowledgedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'platformId': serializer.toJson<int>(platformId),
      'notificationKind': serializer.toJson<String>(notificationKind),
      'targetType': serializer.toJson<String>(targetType),
      'targetId': serializer.toJson<String>(targetId),
      'aboutOn': serializer.toJson<Day>(aboutOn),
      'step': serializer.toJson<String>(step),
      'fireAt': serializer.toJson<DateTime>(fireAt),
      'state': serializer.toJson<PlannedState>(state),
      'checkedAt': serializer.toJson<DateTime?>(checkedAt),
      'acknowledgedAt': serializer.toJson<DateTime?>(acknowledgedAt),
    };
  }

  ScheduledNotificationRow copyWith({
    String? id,
    int? platformId,
    String? notificationKind,
    String? targetType,
    String? targetId,
    Day? aboutOn,
    String? step,
    DateTime? fireAt,
    PlannedState? state,
    Value<DateTime?> checkedAt = const Value.absent(),
    Value<DateTime?> acknowledgedAt = const Value.absent(),
  }) => ScheduledNotificationRow(
    id: id ?? this.id,
    platformId: platformId ?? this.platformId,
    notificationKind: notificationKind ?? this.notificationKind,
    targetType: targetType ?? this.targetType,
    targetId: targetId ?? this.targetId,
    aboutOn: aboutOn ?? this.aboutOn,
    step: step ?? this.step,
    fireAt: fireAt ?? this.fireAt,
    state: state ?? this.state,
    checkedAt: checkedAt.present ? checkedAt.value : this.checkedAt,
    acknowledgedAt: acknowledgedAt.present
        ? acknowledgedAt.value
        : this.acknowledgedAt,
  );
  ScheduledNotificationRow copyWithCompanion(
    ScheduledNotificationTableCompanion data,
  ) {
    return ScheduledNotificationRow(
      id: data.id.present ? data.id.value : this.id,
      platformId: data.platformId.present
          ? data.platformId.value
          : this.platformId,
      notificationKind: data.notificationKind.present
          ? data.notificationKind.value
          : this.notificationKind,
      targetType: data.targetType.present
          ? data.targetType.value
          : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      aboutOn: data.aboutOn.present ? data.aboutOn.value : this.aboutOn,
      step: data.step.present ? data.step.value : this.step,
      fireAt: data.fireAt.present ? data.fireAt.value : this.fireAt,
      state: data.state.present ? data.state.value : this.state,
      checkedAt: data.checkedAt.present ? data.checkedAt.value : this.checkedAt,
      acknowledgedAt: data.acknowledgedAt.present
          ? data.acknowledgedAt.value
          : this.acknowledgedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledNotificationRow(')
          ..write('id: $id, ')
          ..write('platformId: $platformId, ')
          ..write('notificationKind: $notificationKind, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('aboutOn: $aboutOn, ')
          ..write('step: $step, ')
          ..write('fireAt: $fireAt, ')
          ..write('state: $state, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('acknowledgedAt: $acknowledgedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    platformId,
    notificationKind,
    targetType,
    targetId,
    aboutOn,
    step,
    fireAt,
    state,
    checkedAt,
    acknowledgedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledNotificationRow &&
          other.id == this.id &&
          other.platformId == this.platformId &&
          other.notificationKind == this.notificationKind &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId &&
          other.aboutOn == this.aboutOn &&
          other.step == this.step &&
          other.fireAt == this.fireAt &&
          other.state == this.state &&
          other.checkedAt == this.checkedAt &&
          other.acknowledgedAt == this.acknowledgedAt);
}

class ScheduledNotificationTableCompanion
    extends UpdateCompanion<ScheduledNotificationRow> {
  final Value<String> id;
  final Value<int> platformId;
  final Value<String> notificationKind;
  final Value<String> targetType;
  final Value<String> targetId;
  final Value<Day> aboutOn;
  final Value<String> step;
  final Value<DateTime> fireAt;
  final Value<PlannedState> state;
  final Value<DateTime?> checkedAt;
  final Value<DateTime?> acknowledgedAt;
  final Value<int> rowid;
  const ScheduledNotificationTableCompanion({
    this.id = const Value.absent(),
    this.platformId = const Value.absent(),
    this.notificationKind = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.aboutOn = const Value.absent(),
    this.step = const Value.absent(),
    this.fireAt = const Value.absent(),
    this.state = const Value.absent(),
    this.checkedAt = const Value.absent(),
    this.acknowledgedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ScheduledNotificationTableCompanion.insert({
    required String id,
    required int platformId,
    required String notificationKind,
    required String targetType,
    required String targetId,
    required Day aboutOn,
    required String step,
    required DateTime fireAt,
    required PlannedState state,
    this.checkedAt = const Value.absent(),
    this.acknowledgedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       platformId = Value(platformId),
       notificationKind = Value(notificationKind),
       targetType = Value(targetType),
       targetId = Value(targetId),
       aboutOn = Value(aboutOn),
       step = Value(step),
       fireAt = Value(fireAt),
       state = Value(state);
  static Insertable<ScheduledNotificationRow> custom({
    Expression<String>? id,
    Expression<int>? platformId,
    Expression<String>? notificationKind,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<String>? aboutOn,
    Expression<String>? step,
    Expression<int>? fireAt,
    Expression<String>? state,
    Expression<int>? checkedAt,
    Expression<int>? acknowledgedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (platformId != null) 'platform_id': platformId,
      if (notificationKind != null) 'notification_kind': notificationKind,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (aboutOn != null) 'about_on': aboutOn,
      if (step != null) 'step': step,
      if (fireAt != null) 'fire_at': fireAt,
      if (state != null) 'state': state,
      if (checkedAt != null) 'checked_at': checkedAt,
      if (acknowledgedAt != null) 'acknowledged_at': acknowledgedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ScheduledNotificationTableCompanion copyWith({
    Value<String>? id,
    Value<int>? platformId,
    Value<String>? notificationKind,
    Value<String>? targetType,
    Value<String>? targetId,
    Value<Day>? aboutOn,
    Value<String>? step,
    Value<DateTime>? fireAt,
    Value<PlannedState>? state,
    Value<DateTime?>? checkedAt,
    Value<DateTime?>? acknowledgedAt,
    Value<int>? rowid,
  }) {
    return ScheduledNotificationTableCompanion(
      id: id ?? this.id,
      platformId: platformId ?? this.platformId,
      notificationKind: notificationKind ?? this.notificationKind,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      aboutOn: aboutOn ?? this.aboutOn,
      step: step ?? this.step,
      fireAt: fireAt ?? this.fireAt,
      state: state ?? this.state,
      checkedAt: checkedAt ?? this.checkedAt,
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (platformId.present) {
      map['platform_id'] = Variable<int>(platformId.value);
    }
    if (notificationKind.present) {
      map['notification_kind'] = Variable<String>(notificationKind.value);
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(targetType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (aboutOn.present) {
      map['about_on'] = Variable<String>(
        $ScheduledNotificationTableTable.$converteraboutOn.toSql(aboutOn.value),
      );
    }
    if (step.present) {
      map['step'] = Variable<String>(step.value);
    }
    if (fireAt.present) {
      map['fire_at'] = Variable<int>(
        $ScheduledNotificationTableTable.$converterfireAt.toSql(fireAt.value),
      );
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $ScheduledNotificationTableTable.$converterstate.toSql(state.value),
      );
    }
    if (checkedAt.present) {
      map['checked_at'] = Variable<int>(
        $ScheduledNotificationTableTable.$convertercheckedAtn.toSql(
          checkedAt.value,
        ),
      );
    }
    if (acknowledgedAt.present) {
      map['acknowledged_at'] = Variable<int>(
        $ScheduledNotificationTableTable.$converteracknowledgedAtn.toSql(
          acknowledgedAt.value,
        ),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledNotificationTableCompanion(')
          ..write('id: $id, ')
          ..write('platformId: $platformId, ')
          ..write('notificationKind: $notificationKind, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('aboutOn: $aboutOn, ')
          ..write('step: $step, ')
          ..write('fireAt: $fireAt, ')
          ..write('state: $state, ')
          ..write('checkedAt: $checkedAt, ')
          ..write('acknowledgedAt: $acknowledgedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SuggestionTableTable extends SuggestionTable
    with TableInfo<$SuggestionTableTable, SuggestionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SuggestionTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SuggestionTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($SuggestionTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SuggestionTableTable.$converterdeletedAtn);
  static const VerificationMeta _suggestionTypeMeta = const VerificationMeta(
    'suggestionType',
  );
  @override
  late final GeneratedColumn<String> suggestionType = GeneratedColumn<String>(
    'suggestion_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currencyMeta = const VerificationMeta(
    'currency',
  );
  @override
  late final GeneratedColumn<String> currency = GeneratedColumn<String>(
    'currency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES currency (code)',
    ),
  );
  static const VerificationMeta _estimatedImpactMinorMeta =
      const VerificationMeta('estimatedImpactMinor');
  @override
  late final GeneratedColumn<int> estimatedImpactMinor = GeneratedColumn<int>(
    'estimated_impact_minor',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> shownOn =
      GeneratedColumn<String>(
        'shown_on',
        aliasedName,
        false,
        check: () => isDay(shownOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($SuggestionTableTable.$convertershownOn);
  static const VerificationMeta _wasUrgentMeta = const VerificationMeta(
    'wasUrgent',
  );
  @override
  late final GeneratedColumn<bool> wasUrgent = GeneratedColumn<bool>(
    'was_urgent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("was_urgent" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SuggestionState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        check: () => state.isIn(const [
          'shown',
          'snoozed',
          'accepted',
          'dismissed',
          'expired',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SuggestionState>($SuggestionTableTable.$converterstate);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> decidedOn =
      GeneratedColumn<String>(
        'decided_on',
        aliasedName,
        true,
        check: () => isDay(decidedOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($SuggestionTableTable.$converterdecidedOnn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> decidedAt =
      GeneratedColumn<int>(
        'decided_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($SuggestionTableTable.$converterdecidedAtn);
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> untilOn =
      GeneratedColumn<String>(
        'until_on',
        aliasedName,
        true,
        check: () => isDay(untilOn),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($SuggestionTableTable.$converteruntilOnn);
  static const VerificationMeta _isForgivenMeta = const VerificationMeta(
    'isForgiven',
  );
  @override
  late final GeneratedColumn<bool> isForgiven = GeneratedColumn<bool>(
    'is_forgiven',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_forgiven" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    suggestionType,
    targetId,
    currency,
    estimatedImpactMinor,
    shownOn,
    wasUrgent,
    state,
    decidedOn,
    decidedAt,
    untilOn,
    isForgiven,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'suggestion';
  @override
  VerificationContext validateIntegrity(
    Insertable<SuggestionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('suggestion_type')) {
      context.handle(
        _suggestionTypeMeta,
        suggestionType.isAcceptableOrUnknown(
          data['suggestion_type']!,
          _suggestionTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_suggestionTypeMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('currency')) {
      context.handle(
        _currencyMeta,
        currency.isAcceptableOrUnknown(data['currency']!, _currencyMeta),
      );
    }
    if (data.containsKey('estimated_impact_minor')) {
      context.handle(
        _estimatedImpactMinorMeta,
        estimatedImpactMinor.isAcceptableOrUnknown(
          data['estimated_impact_minor']!,
          _estimatedImpactMinorMeta,
        ),
      );
    }
    if (data.containsKey('was_urgent')) {
      context.handle(
        _wasUrgentMeta,
        wasUrgent.isAcceptableOrUnknown(data['was_urgent']!, _wasUrgentMeta),
      );
    } else if (isInserting) {
      context.missing(_wasUrgentMeta);
    }
    if (data.containsKey('is_forgiven')) {
      context.handle(
        _isForgivenMeta,
        isForgiven.isAcceptableOrUnknown(data['is_forgiven']!, _isForgivenMeta),
      );
    } else if (isInserting) {
      context.missing(_isForgivenMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SuggestionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SuggestionRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $SuggestionTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $SuggestionTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $SuggestionTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      suggestionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}suggestion_type'],
      )!,
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      currency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}currency'],
      ),
      estimatedImpactMinor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_impact_minor'],
      ),
      shownOn: $SuggestionTableTable.$convertershownOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}shown_on'],
        )!,
      ),
      wasUrgent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}was_urgent'],
      )!,
      state: $SuggestionTableTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      decidedOn: $SuggestionTableTable.$converterdecidedOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}decided_on'],
        ),
      ),
      decidedAt: $SuggestionTableTable.$converterdecidedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}decided_at'],
        ),
      ),
      untilOn: $SuggestionTableTable.$converteruntilOnn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}until_on'],
        ),
      ),
      isForgiven: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_forgiven'],
      )!,
    );
  }

  @override
  $SuggestionTableTable createAlias(String alias) {
    return $SuggestionTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<Day, String> $convertershownOn = const DayConverter();
  static TypeConverter<SuggestionState, String> $converterstate =
      const EnumConverter(SuggestionState.values);
  static TypeConverter<Day, String> $converterdecidedOn = const DayConverter();
  static TypeConverter<Day?, String?> $converterdecidedOnn =
      NullAwareTypeConverter.wrap($converterdecidedOn);
  static TypeConverter<DateTime, int> $converterdecidedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdecidedAtn =
      NullAwareTypeConverter.wrap($converterdecidedAt);
  static TypeConverter<Day, String> $converteruntilOn = const DayConverter();
  static TypeConverter<Day?, String?> $converteruntilOnn =
      NullAwareTypeConverter.wrap($converteruntilOn);
  @override
  bool get isStrict => true;
}

class SuggestionRow extends DataClass implements Insertable<SuggestionRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  /// `SUG-001`.
  final String suggestionType;

  /// A series, a payment, or a date of a series: `<series>@2026-03-10`.
  final String targetId;

  /// The two go together: what it was thought to change in a year.
  final String? currency;
  final int? estimatedImpactMinor;
  final Day shownOn;
  final bool wasUrgent;
  final SuggestionState state;
  final Day? decidedOn;

  /// When the user answered. Null for one that held no more by itself.
  final DateTime? decidedAt;

  /// The day a snoozed one comes back.
  final Day? untilOn;

  /// The user asked for this kind again since: it no longer counts against it.
  final bool isForgiven;
  const SuggestionRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.suggestionType,
    required this.targetId,
    this.currency,
    this.estimatedImpactMinor,
    required this.shownOn,
    required this.wasUrgent,
    required this.state,
    this.decidedOn,
    this.decidedAt,
    this.untilOn,
    required this.isForgiven,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $SuggestionTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $SuggestionTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $SuggestionTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    map['suggestion_type'] = Variable<String>(suggestionType);
    map['target_id'] = Variable<String>(targetId);
    if (!nullToAbsent || currency != null) {
      map['currency'] = Variable<String>(currency);
    }
    if (!nullToAbsent || estimatedImpactMinor != null) {
      map['estimated_impact_minor'] = Variable<int>(estimatedImpactMinor);
    }
    {
      map['shown_on'] = Variable<String>(
        $SuggestionTableTable.$convertershownOn.toSql(shownOn),
      );
    }
    map['was_urgent'] = Variable<bool>(wasUrgent);
    {
      map['state'] = Variable<String>(
        $SuggestionTableTable.$converterstate.toSql(state),
      );
    }
    if (!nullToAbsent || decidedOn != null) {
      map['decided_on'] = Variable<String>(
        $SuggestionTableTable.$converterdecidedOnn.toSql(decidedOn),
      );
    }
    if (!nullToAbsent || decidedAt != null) {
      map['decided_at'] = Variable<int>(
        $SuggestionTableTable.$converterdecidedAtn.toSql(decidedAt),
      );
    }
    if (!nullToAbsent || untilOn != null) {
      map['until_on'] = Variable<String>(
        $SuggestionTableTable.$converteruntilOnn.toSql(untilOn),
      );
    }
    map['is_forgiven'] = Variable<bool>(isForgiven);
    return map;
  }

  SuggestionTableCompanion toCompanion(bool nullToAbsent) {
    return SuggestionTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      suggestionType: Value(suggestionType),
      targetId: Value(targetId),
      currency: currency == null && nullToAbsent
          ? const Value.absent()
          : Value(currency),
      estimatedImpactMinor: estimatedImpactMinor == null && nullToAbsent
          ? const Value.absent()
          : Value(estimatedImpactMinor),
      shownOn: Value(shownOn),
      wasUrgent: Value(wasUrgent),
      state: Value(state),
      decidedOn: decidedOn == null && nullToAbsent
          ? const Value.absent()
          : Value(decidedOn),
      decidedAt: decidedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(decidedAt),
      untilOn: untilOn == null && nullToAbsent
          ? const Value.absent()
          : Value(untilOn),
      isForgiven: Value(isForgiven),
    );
  }

  factory SuggestionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SuggestionRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      suggestionType: serializer.fromJson<String>(json['suggestionType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      currency: serializer.fromJson<String?>(json['currency']),
      estimatedImpactMinor: serializer.fromJson<int?>(
        json['estimatedImpactMinor'],
      ),
      shownOn: serializer.fromJson<Day>(json['shownOn']),
      wasUrgent: serializer.fromJson<bool>(json['wasUrgent']),
      state: serializer.fromJson<SuggestionState>(json['state']),
      decidedOn: serializer.fromJson<Day?>(json['decidedOn']),
      decidedAt: serializer.fromJson<DateTime?>(json['decidedAt']),
      untilOn: serializer.fromJson<Day?>(json['untilOn']),
      isForgiven: serializer.fromJson<bool>(json['isForgiven']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'suggestionType': serializer.toJson<String>(suggestionType),
      'targetId': serializer.toJson<String>(targetId),
      'currency': serializer.toJson<String?>(currency),
      'estimatedImpactMinor': serializer.toJson<int?>(estimatedImpactMinor),
      'shownOn': serializer.toJson<Day>(shownOn),
      'wasUrgent': serializer.toJson<bool>(wasUrgent),
      'state': serializer.toJson<SuggestionState>(state),
      'decidedOn': serializer.toJson<Day?>(decidedOn),
      'decidedAt': serializer.toJson<DateTime?>(decidedAt),
      'untilOn': serializer.toJson<Day?>(untilOn),
      'isForgiven': serializer.toJson<bool>(isForgiven),
    };
  }

  SuggestionRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    String? suggestionType,
    String? targetId,
    Value<String?> currency = const Value.absent(),
    Value<int?> estimatedImpactMinor = const Value.absent(),
    Day? shownOn,
    bool? wasUrgent,
    SuggestionState? state,
    Value<Day?> decidedOn = const Value.absent(),
    Value<DateTime?> decidedAt = const Value.absent(),
    Value<Day?> untilOn = const Value.absent(),
    bool? isForgiven,
  }) => SuggestionRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    suggestionType: suggestionType ?? this.suggestionType,
    targetId: targetId ?? this.targetId,
    currency: currency.present ? currency.value : this.currency,
    estimatedImpactMinor: estimatedImpactMinor.present
        ? estimatedImpactMinor.value
        : this.estimatedImpactMinor,
    shownOn: shownOn ?? this.shownOn,
    wasUrgent: wasUrgent ?? this.wasUrgent,
    state: state ?? this.state,
    decidedOn: decidedOn.present ? decidedOn.value : this.decidedOn,
    decidedAt: decidedAt.present ? decidedAt.value : this.decidedAt,
    untilOn: untilOn.present ? untilOn.value : this.untilOn,
    isForgiven: isForgiven ?? this.isForgiven,
  );
  SuggestionRow copyWithCompanion(SuggestionTableCompanion data) {
    return SuggestionRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      suggestionType: data.suggestionType.present
          ? data.suggestionType.value
          : this.suggestionType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      currency: data.currency.present ? data.currency.value : this.currency,
      estimatedImpactMinor: data.estimatedImpactMinor.present
          ? data.estimatedImpactMinor.value
          : this.estimatedImpactMinor,
      shownOn: data.shownOn.present ? data.shownOn.value : this.shownOn,
      wasUrgent: data.wasUrgent.present ? data.wasUrgent.value : this.wasUrgent,
      state: data.state.present ? data.state.value : this.state,
      decidedOn: data.decidedOn.present ? data.decidedOn.value : this.decidedOn,
      decidedAt: data.decidedAt.present ? data.decidedAt.value : this.decidedAt,
      untilOn: data.untilOn.present ? data.untilOn.value : this.untilOn,
      isForgiven: data.isForgiven.present
          ? data.isForgiven.value
          : this.isForgiven,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('suggestionType: $suggestionType, ')
          ..write('targetId: $targetId, ')
          ..write('currency: $currency, ')
          ..write('estimatedImpactMinor: $estimatedImpactMinor, ')
          ..write('shownOn: $shownOn, ')
          ..write('wasUrgent: $wasUrgent, ')
          ..write('state: $state, ')
          ..write('decidedOn: $decidedOn, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('untilOn: $untilOn, ')
          ..write('isForgiven: $isForgiven')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    suggestionType,
    targetId,
    currency,
    estimatedImpactMinor,
    shownOn,
    wasUrgent,
    state,
    decidedOn,
    decidedAt,
    untilOn,
    isForgiven,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SuggestionRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.suggestionType == this.suggestionType &&
          other.targetId == this.targetId &&
          other.currency == this.currency &&
          other.estimatedImpactMinor == this.estimatedImpactMinor &&
          other.shownOn == this.shownOn &&
          other.wasUrgent == this.wasUrgent &&
          other.state == this.state &&
          other.decidedOn == this.decidedOn &&
          other.decidedAt == this.decidedAt &&
          other.untilOn == this.untilOn &&
          other.isForgiven == this.isForgiven);
}

class SuggestionTableCompanion extends UpdateCompanion<SuggestionRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<String> suggestionType;
  final Value<String> targetId;
  final Value<String?> currency;
  final Value<int?> estimatedImpactMinor;
  final Value<Day> shownOn;
  final Value<bool> wasUrgent;
  final Value<SuggestionState> state;
  final Value<Day?> decidedOn;
  final Value<DateTime?> decidedAt;
  final Value<Day?> untilOn;
  final Value<bool> isForgiven;
  final Value<int> rowid;
  const SuggestionTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.suggestionType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.currency = const Value.absent(),
    this.estimatedImpactMinor = const Value.absent(),
    this.shownOn = const Value.absent(),
    this.wasUrgent = const Value.absent(),
    this.state = const Value.absent(),
    this.decidedOn = const Value.absent(),
    this.decidedAt = const Value.absent(),
    this.untilOn = const Value.absent(),
    this.isForgiven = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SuggestionTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required String suggestionType,
    required String targetId,
    this.currency = const Value.absent(),
    this.estimatedImpactMinor = const Value.absent(),
    required Day shownOn,
    required bool wasUrgent,
    required SuggestionState state,
    this.decidedOn = const Value.absent(),
    this.decidedAt = const Value.absent(),
    this.untilOn = const Value.absent(),
    required bool isForgiven,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       suggestionType = Value(suggestionType),
       targetId = Value(targetId),
       shownOn = Value(shownOn),
       wasUrgent = Value(wasUrgent),
       state = Value(state),
       isForgiven = Value(isForgiven);
  static Insertable<SuggestionRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? suggestionType,
    Expression<String>? targetId,
    Expression<String>? currency,
    Expression<int>? estimatedImpactMinor,
    Expression<String>? shownOn,
    Expression<bool>? wasUrgent,
    Expression<String>? state,
    Expression<String>? decidedOn,
    Expression<int>? decidedAt,
    Expression<String>? untilOn,
    Expression<bool>? isForgiven,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (suggestionType != null) 'suggestion_type': suggestionType,
      if (targetId != null) 'target_id': targetId,
      if (currency != null) 'currency': currency,
      if (estimatedImpactMinor != null)
        'estimated_impact_minor': estimatedImpactMinor,
      if (shownOn != null) 'shown_on': shownOn,
      if (wasUrgent != null) 'was_urgent': wasUrgent,
      if (state != null) 'state': state,
      if (decidedOn != null) 'decided_on': decidedOn,
      if (decidedAt != null) 'decided_at': decidedAt,
      if (untilOn != null) 'until_on': untilOn,
      if (isForgiven != null) 'is_forgiven': isForgiven,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SuggestionTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<String>? suggestionType,
    Value<String>? targetId,
    Value<String?>? currency,
    Value<int?>? estimatedImpactMinor,
    Value<Day>? shownOn,
    Value<bool>? wasUrgent,
    Value<SuggestionState>? state,
    Value<Day?>? decidedOn,
    Value<DateTime?>? decidedAt,
    Value<Day?>? untilOn,
    Value<bool>? isForgiven,
    Value<int>? rowid,
  }) {
    return SuggestionTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      suggestionType: suggestionType ?? this.suggestionType,
      targetId: targetId ?? this.targetId,
      currency: currency ?? this.currency,
      estimatedImpactMinor: estimatedImpactMinor ?? this.estimatedImpactMinor,
      shownOn: shownOn ?? this.shownOn,
      wasUrgent: wasUrgent ?? this.wasUrgent,
      state: state ?? this.state,
      decidedOn: decidedOn ?? this.decidedOn,
      decidedAt: decidedAt ?? this.decidedAt,
      untilOn: untilOn ?? this.untilOn,
      isForgiven: isForgiven ?? this.isForgiven,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $SuggestionTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $SuggestionTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $SuggestionTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (suggestionType.present) {
      map['suggestion_type'] = Variable<String>(suggestionType.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (currency.present) {
      map['currency'] = Variable<String>(currency.value);
    }
    if (estimatedImpactMinor.present) {
      map['estimated_impact_minor'] = Variable<int>(estimatedImpactMinor.value);
    }
    if (shownOn.present) {
      map['shown_on'] = Variable<String>(
        $SuggestionTableTable.$convertershownOn.toSql(shownOn.value),
      );
    }
    if (wasUrgent.present) {
      map['was_urgent'] = Variable<bool>(wasUrgent.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $SuggestionTableTable.$converterstate.toSql(state.value),
      );
    }
    if (decidedOn.present) {
      map['decided_on'] = Variable<String>(
        $SuggestionTableTable.$converterdecidedOnn.toSql(decidedOn.value),
      );
    }
    if (decidedAt.present) {
      map['decided_at'] = Variable<int>(
        $SuggestionTableTable.$converterdecidedAtn.toSql(decidedAt.value),
      );
    }
    if (untilOn.present) {
      map['until_on'] = Variable<String>(
        $SuggestionTableTable.$converteruntilOnn.toSql(untilOn.value),
      );
    }
    if (isForgiven.present) {
      map['is_forgiven'] = Variable<bool>(isForgiven.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SuggestionTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('suggestionType: $suggestionType, ')
          ..write('targetId: $targetId, ')
          ..write('currency: $currency, ')
          ..write('estimatedImpactMinor: $estimatedImpactMinor, ')
          ..write('shownOn: $shownOn, ')
          ..write('wasUrgent: $wasUrgent, ')
          ..write('state: $state, ')
          ..write('decidedOn: $decidedOn, ')
          ..write('decidedAt: $decidedAt, ')
          ..write('untilOn: $untilOn, ')
          ..write('isForgiven: $isForgiven, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RatingTableTable extends RatingTable
    with TableInfo<$RatingTableTable, RatingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RatingTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _householdIdMeta = const VerificationMeta(
    'householdId',
  );
  @override
  late final GeneratedColumn<String> householdId = GeneratedColumn<String>(
    'household_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES household (id)',
    ),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    check: () => isIdentifier(id),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> createdAt =
      GeneratedColumn<int>(
        'created_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RatingTableTable.$convertercreatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> updatedAt =
      GeneratedColumn<int>(
        'updated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RatingTableTable.$converterupdatedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime?, int> deletedAt =
      GeneratedColumn<int>(
        'deleted_at',
        aliasedName,
        true,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
      ).withConverter<DateTime?>($RatingTableTable.$converterdeletedAtn);
  @override
  late final GeneratedColumnWithTypeConverter<RatingTarget, String> targetType =
      GeneratedColumn<String>(
        'target_type',
        aliasedName,
        false,
        check: () => targetType.isIn(const ['transaction', 'series']),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<RatingTarget>($RatingTableTable.$convertertargetType);
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day?, String> periodStart =
      GeneratedColumn<String>(
        'period_start',
        aliasedName,
        true,
        check: () => isDay(periodStart),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Day?>($RatingTableTable.$converterperiodStartn);
  @override
  late final GeneratedColumnWithTypeConverter<Judgement?, String> value =
      GeneratedColumn<String>(
        'value',
        aliasedName,
        true,
        check: () => value.isIn(const ['worth_it', 'okay', 'regret']),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Judgement?>($RatingTableTable.$convertervaluen);
  @override
  late final GeneratedColumnWithTypeConverter<UseLevel?, String> useLevel =
      GeneratedColumn<String>(
        'use_level',
        aliasedName,
        true,
        check: () => useLevel.isIn(const ['often', 'sometimes', 'never']),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<UseLevel?>($RatingTableTable.$converteruseLeveln);
  static const VerificationMeta _useCountMeta = const VerificationMeta(
    'useCount',
  );
  @override
  late final GeneratedColumn<int> useCount = GeneratedColumn<int>(
    'use_count',
    aliasedName,
    true,
    check: () => ComparableExpr(useCount).isBiggerOrEqualValue(0),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Day, String> promptOn =
      GeneratedColumn<String>(
        'prompt_on',
        aliasedName,
        false,
        check: () => isDay(promptOn),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Day>($RatingTableTable.$converterpromptOn);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> ratedAt =
      GeneratedColumn<int>(
        'rated_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($RatingTableTable.$converterratedAt);
  @override
  List<GeneratedColumn> get $columns => [
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    targetType,
    targetId,
    periodStart,
    value,
    useLevel,
    useCount,
    promptOn,
    ratedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'rating';
  @override
  VerificationContext validateIntegrity(
    Insertable<RatingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('household_id')) {
      context.handle(
        _householdIdMeta,
        householdId.isAcceptableOrUnknown(
          data['household_id']!,
          _householdIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_householdIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    } else if (isInserting) {
      context.missing(_targetIdMeta);
    }
    if (data.containsKey('use_count')) {
      context.handle(
        _useCountMeta,
        useCount.isAcceptableOrUnknown(data['use_count']!, _useCountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RatingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RatingRow(
      householdId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}household_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      createdAt: $RatingTableTable.$convertercreatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}created_at'],
        )!,
      ),
      updatedAt: $RatingTableTable.$converterupdatedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}updated_at'],
        )!,
      ),
      deletedAt: $RatingTableTable.$converterdeletedAtn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}deleted_at'],
        ),
      ),
      targetType: $RatingTableTable.$convertertargetType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}target_type'],
        )!,
      ),
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      )!,
      periodStart: $RatingTableTable.$converterperiodStartn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}period_start'],
        ),
      ),
      value: $RatingTableTable.$convertervaluen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}value'],
        ),
      ),
      useLevel: $RatingTableTable.$converteruseLeveln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}use_level'],
        ),
      ),
      useCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}use_count'],
      ),
      promptOn: $RatingTableTable.$converterpromptOn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}prompt_on'],
        )!,
      ),
      ratedAt: $RatingTableTable.$converterratedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}rated_at'],
        )!,
      ),
    );
  }

  @override
  $RatingTableTable createAlias(String alias) {
    return $RatingTableTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertercreatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterupdatedAt =
      const InstantConverter();
  static TypeConverter<DateTime, int> $converterdeletedAt =
      const InstantConverter();
  static TypeConverter<DateTime?, int?> $converterdeletedAtn =
      NullAwareTypeConverter.wrap($converterdeletedAt);
  static TypeConverter<RatingTarget, String> $convertertargetType =
      const EnumConverter(RatingTarget.values);
  static TypeConverter<Day, String> $converterperiodStart =
      const DayConverter();
  static TypeConverter<Day?, String?> $converterperiodStartn =
      NullAwareTypeConverter.wrap($converterperiodStart);
  static TypeConverter<Judgement, String> $convertervalue = const EnumConverter(
    Judgement.values,
  );
  static TypeConverter<Judgement?, String?> $convertervaluen =
      NullAwareTypeConverter.wrap($convertervalue);
  static TypeConverter<UseLevel, String> $converteruseLevel =
      const EnumConverter(UseLevel.values);
  static TypeConverter<UseLevel?, String?> $converteruseLeveln =
      NullAwareTypeConverter.wrap($converteruseLevel);
  static TypeConverter<Day, String> $converterpromptOn = const DayConverter();
  static TypeConverter<DateTime, int> $converterratedAt =
      const InstantConverter();
  @override
  bool get isStrict => true;
}

class RatingRow extends DataClass implements Insertable<RatingRow> {
  final String householdId;
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final RatingTarget targetType;
  final String targetId;

  /// The first day of the month that is told about. Only for a series.
  final Day? periodStart;
  final Judgement? value;
  final UseLevel? useLevel;
  final int? useCount;

  /// The day the question was due.
  final Day promptOn;
  final DateTime ratedAt;
  const RatingRow({
    required this.householdId,
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.deletedAt,
    required this.targetType,
    required this.targetId,
    this.periodStart,
    this.value,
    this.useLevel,
    this.useCount,
    required this.promptOn,
    required this.ratedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['household_id'] = Variable<String>(householdId);
    map['id'] = Variable<String>(id);
    {
      map['created_at'] = Variable<int>(
        $RatingTableTable.$convertercreatedAt.toSql(createdAt),
      );
    }
    {
      map['updated_at'] = Variable<int>(
        $RatingTableTable.$converterupdatedAt.toSql(updatedAt),
      );
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(
        $RatingTableTable.$converterdeletedAtn.toSql(deletedAt),
      );
    }
    {
      map['target_type'] = Variable<String>(
        $RatingTableTable.$convertertargetType.toSql(targetType),
      );
    }
    map['target_id'] = Variable<String>(targetId);
    if (!nullToAbsent || periodStart != null) {
      map['period_start'] = Variable<String>(
        $RatingTableTable.$converterperiodStartn.toSql(periodStart),
      );
    }
    if (!nullToAbsent || value != null) {
      map['value'] = Variable<String>(
        $RatingTableTable.$convertervaluen.toSql(value),
      );
    }
    if (!nullToAbsent || useLevel != null) {
      map['use_level'] = Variable<String>(
        $RatingTableTable.$converteruseLeveln.toSql(useLevel),
      );
    }
    if (!nullToAbsent || useCount != null) {
      map['use_count'] = Variable<int>(useCount);
    }
    {
      map['prompt_on'] = Variable<String>(
        $RatingTableTable.$converterpromptOn.toSql(promptOn),
      );
    }
    {
      map['rated_at'] = Variable<int>(
        $RatingTableTable.$converterratedAt.toSql(ratedAt),
      );
    }
    return map;
  }

  RatingTableCompanion toCompanion(bool nullToAbsent) {
    return RatingTableCompanion(
      householdId: Value(householdId),
      id: Value(id),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      targetType: Value(targetType),
      targetId: Value(targetId),
      periodStart: periodStart == null && nullToAbsent
          ? const Value.absent()
          : Value(periodStart),
      value: value == null && nullToAbsent
          ? const Value.absent()
          : Value(value),
      useLevel: useLevel == null && nullToAbsent
          ? const Value.absent()
          : Value(useLevel),
      useCount: useCount == null && nullToAbsent
          ? const Value.absent()
          : Value(useCount),
      promptOn: Value(promptOn),
      ratedAt: Value(ratedAt),
    );
  }

  factory RatingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RatingRow(
      householdId: serializer.fromJson<String>(json['householdId']),
      id: serializer.fromJson<String>(json['id']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      targetType: serializer.fromJson<RatingTarget>(json['targetType']),
      targetId: serializer.fromJson<String>(json['targetId']),
      periodStart: serializer.fromJson<Day?>(json['periodStart']),
      value: serializer.fromJson<Judgement?>(json['value']),
      useLevel: serializer.fromJson<UseLevel?>(json['useLevel']),
      useCount: serializer.fromJson<int?>(json['useCount']),
      promptOn: serializer.fromJson<Day>(json['promptOn']),
      ratedAt: serializer.fromJson<DateTime>(json['ratedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'householdId': serializer.toJson<String>(householdId),
      'id': serializer.toJson<String>(id),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'targetType': serializer.toJson<RatingTarget>(targetType),
      'targetId': serializer.toJson<String>(targetId),
      'periodStart': serializer.toJson<Day?>(periodStart),
      'value': serializer.toJson<Judgement?>(value),
      'useLevel': serializer.toJson<UseLevel?>(useLevel),
      'useCount': serializer.toJson<int?>(useCount),
      'promptOn': serializer.toJson<Day>(promptOn),
      'ratedAt': serializer.toJson<DateTime>(ratedAt),
    };
  }

  RatingRow copyWith({
    String? householdId,
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    RatingTarget? targetType,
    String? targetId,
    Value<Day?> periodStart = const Value.absent(),
    Value<Judgement?> value = const Value.absent(),
    Value<UseLevel?> useLevel = const Value.absent(),
    Value<int?> useCount = const Value.absent(),
    Day? promptOn,
    DateTime? ratedAt,
  }) => RatingRow(
    householdId: householdId ?? this.householdId,
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    targetType: targetType ?? this.targetType,
    targetId: targetId ?? this.targetId,
    periodStart: periodStart.present ? periodStart.value : this.periodStart,
    value: value.present ? value.value : this.value,
    useLevel: useLevel.present ? useLevel.value : this.useLevel,
    useCount: useCount.present ? useCount.value : this.useCount,
    promptOn: promptOn ?? this.promptOn,
    ratedAt: ratedAt ?? this.ratedAt,
  );
  RatingRow copyWithCompanion(RatingTableCompanion data) {
    return RatingRow(
      householdId: data.householdId.present
          ? data.householdId.value
          : this.householdId,
      id: data.id.present ? data.id.value : this.id,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      targetType: data.targetType.present
          ? data.targetType.value
          : this.targetType,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      periodStart: data.periodStart.present
          ? data.periodStart.value
          : this.periodStart,
      value: data.value.present ? data.value.value : this.value,
      useLevel: data.useLevel.present ? data.useLevel.value : this.useLevel,
      useCount: data.useCount.present ? data.useCount.value : this.useCount,
      promptOn: data.promptOn.present ? data.promptOn.value : this.promptOn,
      ratedAt: data.ratedAt.present ? data.ratedAt.value : this.ratedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RatingRow(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('periodStart: $periodStart, ')
          ..write('value: $value, ')
          ..write('useLevel: $useLevel, ')
          ..write('useCount: $useCount, ')
          ..write('promptOn: $promptOn, ')
          ..write('ratedAt: $ratedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    householdId,
    id,
    createdAt,
    updatedAt,
    deletedAt,
    targetType,
    targetId,
    periodStart,
    value,
    useLevel,
    useCount,
    promptOn,
    ratedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RatingRow &&
          other.householdId == this.householdId &&
          other.id == this.id &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.targetType == this.targetType &&
          other.targetId == this.targetId &&
          other.periodStart == this.periodStart &&
          other.value == this.value &&
          other.useLevel == this.useLevel &&
          other.useCount == this.useCount &&
          other.promptOn == this.promptOn &&
          other.ratedAt == this.ratedAt);
}

class RatingTableCompanion extends UpdateCompanion<RatingRow> {
  final Value<String> householdId;
  final Value<String> id;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<RatingTarget> targetType;
  final Value<String> targetId;
  final Value<Day?> periodStart;
  final Value<Judgement?> value;
  final Value<UseLevel?> useLevel;
  final Value<int?> useCount;
  final Value<Day> promptOn;
  final Value<DateTime> ratedAt;
  final Value<int> rowid;
  const RatingTableCompanion({
    this.householdId = const Value.absent(),
    this.id = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.targetType = const Value.absent(),
    this.targetId = const Value.absent(),
    this.periodStart = const Value.absent(),
    this.value = const Value.absent(),
    this.useLevel = const Value.absent(),
    this.useCount = const Value.absent(),
    this.promptOn = const Value.absent(),
    this.ratedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RatingTableCompanion.insert({
    required String householdId,
    required String id,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    required RatingTarget targetType,
    required String targetId,
    this.periodStart = const Value.absent(),
    this.value = const Value.absent(),
    this.useLevel = const Value.absent(),
    this.useCount = const Value.absent(),
    required Day promptOn,
    required DateTime ratedAt,
    this.rowid = const Value.absent(),
  }) : householdId = Value(householdId),
       id = Value(id),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       targetType = Value(targetType),
       targetId = Value(targetId),
       promptOn = Value(promptOn),
       ratedAt = Value(ratedAt);
  static Insertable<RatingRow> custom({
    Expression<String>? householdId,
    Expression<String>? id,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<String>? targetType,
    Expression<String>? targetId,
    Expression<String>? periodStart,
    Expression<String>? value,
    Expression<String>? useLevel,
    Expression<int>? useCount,
    Expression<String>? promptOn,
    Expression<int>? ratedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (householdId != null) 'household_id': householdId,
      if (id != null) 'id': id,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (targetType != null) 'target_type': targetType,
      if (targetId != null) 'target_id': targetId,
      if (periodStart != null) 'period_start': periodStart,
      if (value != null) 'value': value,
      if (useLevel != null) 'use_level': useLevel,
      if (useCount != null) 'use_count': useCount,
      if (promptOn != null) 'prompt_on': promptOn,
      if (ratedAt != null) 'rated_at': ratedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RatingTableCompanion copyWith({
    Value<String>? householdId,
    Value<String>? id,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<RatingTarget>? targetType,
    Value<String>? targetId,
    Value<Day?>? periodStart,
    Value<Judgement?>? value,
    Value<UseLevel?>? useLevel,
    Value<int?>? useCount,
    Value<Day>? promptOn,
    Value<DateTime>? ratedAt,
    Value<int>? rowid,
  }) {
    return RatingTableCompanion(
      householdId: householdId ?? this.householdId,
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      periodStart: periodStart ?? this.periodStart,
      value: value ?? this.value,
      useLevel: useLevel ?? this.useLevel,
      useCount: useCount ?? this.useCount,
      promptOn: promptOn ?? this.promptOn,
      ratedAt: ratedAt ?? this.ratedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (householdId.present) {
      map['household_id'] = Variable<String>(householdId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(
        $RatingTableTable.$convertercreatedAt.toSql(createdAt.value),
      );
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(
        $RatingTableTable.$converterupdatedAt.toSql(updatedAt.value),
      );
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(
        $RatingTableTable.$converterdeletedAtn.toSql(deletedAt.value),
      );
    }
    if (targetType.present) {
      map['target_type'] = Variable<String>(
        $RatingTableTable.$convertertargetType.toSql(targetType.value),
      );
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (periodStart.present) {
      map['period_start'] = Variable<String>(
        $RatingTableTable.$converterperiodStartn.toSql(periodStart.value),
      );
    }
    if (value.present) {
      map['value'] = Variable<String>(
        $RatingTableTable.$convertervaluen.toSql(value.value),
      );
    }
    if (useLevel.present) {
      map['use_level'] = Variable<String>(
        $RatingTableTable.$converteruseLeveln.toSql(useLevel.value),
      );
    }
    if (useCount.present) {
      map['use_count'] = Variable<int>(useCount.value);
    }
    if (promptOn.present) {
      map['prompt_on'] = Variable<String>(
        $RatingTableTable.$converterpromptOn.toSql(promptOn.value),
      );
    }
    if (ratedAt.present) {
      map['rated_at'] = Variable<int>(
        $RatingTableTable.$converterratedAt.toSql(ratedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RatingTableCompanion(')
          ..write('householdId: $householdId, ')
          ..write('id: $id, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('targetType: $targetType, ')
          ..write('targetId: $targetId, ')
          ..write('periodStart: $periodStart, ')
          ..write('value: $value, ')
          ..write('useLevel: $useLevel, ')
          ..write('useCount: $useCount, ')
          ..write('promptOn: $promptOn, ')
          ..write('ratedAt: $ratedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$StoreDatabase extends GeneratedDatabase {
  _$StoreDatabase(QueryExecutor e) : super(e);
  late final $CurrencyTableTable currencyTable = $CurrencyTableTable(this);
  late final $CurrencyFormatTableTable currencyFormatTable =
      $CurrencyFormatTableTable(this);
  late final $ParameterValueTableTable parameterValueTable =
      $ParameterValueTableTable(this);
  late final $RulePackTableTable rulePackTable = $RulePackTableTable(this);
  late final $HouseholdTableTable householdTable = $HouseholdTableTable(this);
  late final $MemberTableTable memberTable = $MemberTableTable(this);
  late final $SettingTableTable settingTable = $SettingTableTable(this);
  late final $PocketSettingTableTable pocketSettingTable =
      $PocketSettingTableTable(this);
  late final $AccountTableTable accountTable = $AccountTableTable(this);
  late final $CategoryTableTable categoryTable = $CategoryTableTable(this);
  late final $PayeeTableTable payeeTable = $PayeeTableTable(this);
  late final $PayeeAliasTableTable payeeAliasTable = $PayeeAliasTableTable(
    this,
  );
  late final $TransactionTableTable transactionTable = $TransactionTableTable(
    this,
  );
  late final $TransactionSplitTableTable transactionSplitTable =
      $TransactionSplitTableTable(this);
  late final $TagTableTable tagTable = $TagTableTable(this);
  late final $TransactionTagTableTable transactionTagTable =
      $TransactionTagTableTable(this);
  late final $ConversionTableTable conversionTable = $ConversionTableTable(
    this,
  );
  late final $CashCountTableTable cashCountTable = $CashCountTableTable(this);
  late final $FxRateTableTable fxRateTable = $FxRateTableTable(this);
  late final $ImportProfileTableTable importProfileTable =
      $ImportProfileTableTable(this);
  late final $ImportBatchTableTable importBatchTable = $ImportBatchTableTable(
    this,
  );
  late final $ImportMergeTableTable importMergeTable = $ImportMergeTableTable(
    this,
  );
  late final $SeriesTableTable seriesTable = $SeriesTableTable(this);
  late final $BudgetTableTable budgetTable = $BudgetTableTable(this);
  late final $BudgetLineTableTable budgetLineTable = $BudgetLineTableTable(
    this,
  );
  late final $BudgetCycleTableTable budgetCycleTable = $BudgetCycleTableTable(
    this,
  );
  late final $SeriesTermsTableTable seriesTermsTable = $SeriesTermsTableTable(
    this,
  );
  late final $OccurrenceTableTable occurrenceTable = $OccurrenceTableTable(
    this,
  );
  late final $SeriesRefusalTableTable seriesRefusalTable =
      $SeriesRefusalTableTable(this);
  late final $DeclinedTransferTableTable declinedTransferTable =
      $DeclinedTransferTableTable(this);
  late final $KeptAmountTableTable keptAmountTable = $KeptAmountTableTable(
    this,
  );
  late final $SnoozeTableTable snoozeTable = $SnoozeTableTable(this);
  late final $ScheduledNotificationTableTable scheduledNotificationTable =
      $ScheduledNotificationTableTable(this);
  late final $SuggestionTableTable suggestionTable = $SuggestionTableTable(
    this,
  );
  late final $RatingTableTable ratingTable = $RatingTableTable(this);
  late final Index accountOrder = Index(
    'account_order',
    'CREATE INDEX account_order ON account (household_id, archived_at, sort_order)',
  );
  late final Index payeeAliasPattern = Index(
    'payee_alias_pattern',
    'CREATE INDEX payee_alias_pattern ON payee_alias (household_id, pattern)',
  );
  late final Index transactionAccountDate = Index(
    'transaction_account_date',
    'CREATE INDEX transaction_account_date ON "transaction" (account_id, date)',
  );
  late final Index transactionHouseholdDate = Index(
    'transaction_household_date',
    'CREATE INDEX transaction_household_date ON "transaction" (household_id, date)',
  );
  late final Index transactionPayeeDate = Index(
    'transaction_payee_date',
    'CREATE INDEX transaction_payee_date ON "transaction" (payee_id, date)',
  );
  late final Index transactionImportHash = Index(
    'transaction_import_hash',
    'CREATE INDEX transaction_import_hash ON "transaction" (import_hash)',
  );
  late final Index transactionExternalRef = Index(
    'transaction_external_ref',
    'CREATE INDEX transaction_external_ref ON "transaction" (account_id, external_ref) WHERE external_ref IS NOT NULL',
  );
  late final Index transactionPeer = Index(
    'transaction_peer',
    'CREATE INDEX transaction_peer ON "transaction" (transfer_peer_id)',
  );
  late final Index transactionStatus = Index(
    'transaction_status',
    'CREATE INDEX transaction_status ON "transaction" (status)',
  );
  late final Index transactionHistory = Index(
    'transaction_history',
    'CREATE INDEX transaction_history ON "transaction" (is_history, date)',
  );
  late final Index transactionFeeOf = Index(
    'transaction_fee_of',
    'CREATE INDEX transaction_fee_of ON "transaction" (fee_of_id) WHERE fee_of_id IS NOT NULL',
  );
  late final Index transactionRestOf = Index(
    'transaction_rest_of',
    'CREATE INDEX transaction_rest_of ON "transaction" (rest_of_id) WHERE rest_of_id IS NOT NULL',
  );
  late final Index transactionRepays = Index(
    'transaction_repays',
    'CREATE INDEX transaction_repays ON "transaction" (repays_transaction_id) WHERE repays_transaction_id IS NOT NULL',
  );
  late final Index splitTransaction = Index(
    'split_transaction',
    'CREATE INDEX split_transaction ON transaction_split (transaction_id)',
  );
  late final Index splitCategory = Index(
    'split_category',
    'CREATE INDEX split_category ON transaction_split (category_id)',
  );
  late final Index conversionOut = Index(
    'conversion_out',
    'CREATE INDEX conversion_out ON conversion (leg_out_id)',
  );
  late final Index conversionIn = Index(
    'conversion_in',
    'CREATE INDEX conversion_in ON conversion (leg_in_id)',
  );
  late final Index fxRatePublished = Index(
    'fx_rate_published',
    'CREATE INDEX fx_rate_published ON fx_rate (provider, base, quote, published_date)',
  );
  late final Index importMergeBatch = Index(
    'import_merge_batch',
    'CREATE INDEX import_merge_batch ON import_merge (batch_id)',
  );
  late final Index importMergeTransaction = Index(
    'import_merge_transaction',
    'CREATE INDEX import_merge_transaction ON import_merge (transaction_id)',
  );
  late final Index importMergePrevious = Index(
    'import_merge_previous',
    'CREATE INDEX import_merge_previous ON import_merge (previous_id) WHERE previous_id IS NOT NULL',
  );
  late final Index keptAmountAccount = Index(
    'kept_amount_account',
    'CREATE INDEX kept_amount_account ON kept_amount (account_id)',
  );
  late final Index suggestionOpen = Index(
    'suggestion_open',
    'CREATE UNIQUE INDEX suggestion_open ON suggestion (household_id, suggestion_type, target_id) WHERE deleted_at IS NULL AND state IN (\'shown\', \'snoozed\')',
  );
  late final Index ratingPeriod = Index(
    'rating_period',
    'CREATE UNIQUE INDEX rating_period ON rating (target_type, target_id, period_start) WHERE deleted_at IS NULL',
  );
  late final Index ratingPurchase = Index(
    'rating_purchase',
    'CREATE UNIQUE INDEX rating_purchase ON rating (target_id) WHERE deleted_at IS NULL AND target_type = \'transaction\'',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    currencyTable,
    currencyFormatTable,
    parameterValueTable,
    rulePackTable,
    householdTable,
    memberTable,
    settingTable,
    pocketSettingTable,
    accountTable,
    categoryTable,
    payeeTable,
    payeeAliasTable,
    transactionTable,
    transactionSplitTable,
    tagTable,
    transactionTagTable,
    conversionTable,
    cashCountTable,
    fxRateTable,
    importProfileTable,
    importBatchTable,
    importMergeTable,
    seriesTable,
    budgetTable,
    budgetLineTable,
    budgetCycleTable,
    seriesTermsTable,
    occurrenceTable,
    seriesRefusalTable,
    declinedTransferTable,
    keptAmountTable,
    snoozeTable,
    scheduledNotificationTable,
    suggestionTable,
    ratingTable,
    accountOrder,
    payeeAliasPattern,
    transactionAccountDate,
    transactionHouseholdDate,
    transactionPayeeDate,
    transactionImportHash,
    transactionExternalRef,
    transactionPeer,
    transactionStatus,
    transactionHistory,
    transactionFeeOf,
    transactionRestOf,
    transactionRepays,
    splitTransaction,
    splitCategory,
    conversionOut,
    conversionIn,
    fxRatePublished,
    importMergeBatch,
    importMergeTransaction,
    importMergePrevious,
    keptAmountAccount,
    suggestionOpen,
    ratingPeriod,
    ratingPurchase,
  ];
}
