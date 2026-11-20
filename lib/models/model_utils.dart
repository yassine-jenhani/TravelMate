import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? parseDate(dynamic v) => v is Timestamp ? v.toDate() : null;
double parseDouble(dynamic v) => (v as num?)?.toDouble() ?? 0.0;
int parseInt(dynamic v) => (v as num?)?.toInt() ?? 0;
String parseString(dynamic v) => (v as String?) ?? '';
List<String> parseStringList(dynamic v) =>
    (v as List?)?.map((e) => e.toString()).toList() ?? const [];