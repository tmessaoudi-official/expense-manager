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
  ];
}
