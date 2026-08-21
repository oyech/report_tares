import 'package:report_tares/models/report_item.dart' as report_item;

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
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdDate': createdDate.toIso8601String(),
        'pic': pic,
        'reportItems': reportItems.map((item) => item.toJson()).toList(),
      };

  factory DailyReportEntry.fromJson(Map<String, dynamic> json) {
    final rawItems = json['reportItems'] as List? ?? [];
    final items = rawItems
        .map((item) => report_item.ReportItem.fromJson(item))
        .toList();
    final firstItemAssignedTo = items.isNotEmpty ? items.first.assignedTo : null;

    return DailyReportEntry(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      createdDate: json['createdDate'] != null
          ? DateTime.parse(json['createdDate'])
          : DateTime.now(),
      pic: json['pic'] ?? firstItemAssignedTo,
      reportItems: items,
    );
  }

  DailyReportEntry copyWith({
    String? id,
    String? title,
    DateTime? createdDate,
    String? pic,
    List<report_item.ReportItem>? reportItems,
  }) {
    return DailyReportEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      createdDate: createdDate ?? this.createdDate,
      pic: pic ?? this.pic,
      reportItems: reportItems ?? this.reportItems,
    );
  }
}
