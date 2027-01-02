import 'package:sqlite3/sqlite3.dart';

/// Writes at [path] the least that is a backup of Money Manager: one account,
/// one purchase. Only for tests.
void writeMoneyManagerSample(String path) {
  sqlite3.open(path)
    ..execute('''
CREATE TABLE ASSETS (ID INTEGER PRIMARY KEY, uid TEXT, NIC_NAME varchar,
  currencyUid TEXT, groupUid TEXT, ZDATA varchar);
CREATE TABLE ASSETGROUP (uid TEXT, TYPE INTEGER);
CREATE TABLE ZCATEGORY (uid TEXT, NAME varchar, pUid TEXT);
CREATE TABLE CURRENCY (uid varchar, ISO varchar);
CREATE TABLE INOUTCOME (AID INTEGER PRIMARY KEY, uid TEXT, IS_DEL INTEGER,
  DO_TYPE VARCHAR, WDATE VARCHAR, assetUid TEXT, AMOUNT_ACCOUNT NUMERIC,
  IN_ZMONEY VARCHAR, currencyUid TEXT, ctgUid TEXT, txUidTrans TEXT,
  ZCONTENT VARCHAR, ZDATA VARCHAR);
CREATE TABLE REPEATTRANSACTION (uid TEXT, IS_DEL INTEGER, DO_TYPE INTEGER,
  REPEAT_TYPE INTEGER, NEXT_DATE INTEGER, assetUid TEXT, toAssetUid TEXT,
  AMOUNT_SUB NUMERIC, ctgUid TEXT, PAYEE VARCHAR, MEMO VARCHAR);
INSERT INTO CURRENCY VALUES ('EUR_EUR', 'EUR');
INSERT INTO ASSETGROUP VALUES ('1', 1);
INSERT INTO ASSETS (uid, NIC_NAME, currencyUid, groupUid)
  VALUES ('a', 'Courant', 'EUR_EUR', '1');
INSERT INTO ZCATEGORY VALUES ('1', 'Food', '0');
INSERT INTO INOUTCOME (uid, IS_DEL, DO_TYPE, WDATE, assetUid, AMOUNT_ACCOUNT,
  IN_ZMONEY, currencyUid, ctgUid, ZCONTENT)
  VALUES ('r', 0, '1', '2026-03-01', 'a', 12, '12', 'EUR_EUR', '1', 'Pain');
''')
    ..close();
}
