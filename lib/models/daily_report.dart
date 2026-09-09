import 'package:report_tares/utils/report_time.dart';
import 'package:report_tares/models/report_item.dart' as report_item;

String formatPicNames(String value) => value
    .split(RegExp(r'[\r\n|]+'))
    .map((name) => name.trim())
    .where((name) => name.isNotEmpty)
    .join(' | ');

class DailyReportEntry {
  final String id;
  final String title;
  final DateTime createdDate;
  final String? pic;
  final List<report_item.ReportItem> reportItems;

  DailyReportEntry({
    required this.id,
    required this.title,
    required this.createdDate,
    this.pic,
    required this.reportItems,
    this.ownerId,
    this.isSynced = false,
  });

  final bool isSynced;
  final String? ownerId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdDate': createdDate.toUtc().toIso8601String(),
        'pic': pic,
        'isSynced': isSynced,
        'reportItems': reportItems.map((item) => item.toJson()).toList(),
        'ownerId': ownerId,
      };

  factory DailyReportEntry.fromJson(Map<String, dynamic> json) {
    final rawItems = json['reportItems'] as List? ?? [];
    final items =
        rawItems.map((item) => report_item.ReportItem.fromJson(item)).toList();

    // Handle pic: convert empty string to null, use null if not present
    final picValue = json['pic'];
    String? finalPic;
    if (picValue != null) {
      final picString = picValue.toString().trim();
      if (picString.isNotEmpty) {
        finalPic = picString;
      }
    }

    final rawCreatedDate = json['createdDate'];
    DateTime parsedDate;
    if (rawCreatedDate != null) {
      parsedDate = ReportTime.parse(rawCreatedDate.toString());
    } else {
      parsedDate = DateTime.now();
    }

    return DailyReportEntry(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      createdDate: parsedDate,
      pic: finalPic,
      isSynced: json['isSynced'] ?? false,
      reportItems: items,
      ownerId: json['ownerId']?.toString(),
    );
  }

  static const _kKeepPic = Object();

  DailyReportEntry copyWith({
    String? id,
    String? title,
    DateTime? createdDate,
    Object? pic = _kKeepPic, // sentinel: if not passed, keep existing value
    List<report_item.ReportItem>? reportItems,
    bool? isSynced,
    String? ownerId,
  }) {
    return DailyReportEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      createdDate: createdDate ?? this.createdDate,
      pic: identical(pic, _kKeepPic) ? this.pic : pic as String?,
      reportItems: reportItems ?? this.reportItems,
      isSynced: isSynced ?? this.isSynced,
      ownerId: ownerId ?? this.ownerId,
    );
  }
}
