import 'package:report_tares/utils/report_time.dart';
import 'package:flutter/material.dart';

enum ProgressStatus {
  done,
  berlanjut,
  reschedule,
  cancel,
}

class ReportItem {
  final String id;
  final DateTime date;
  final String location;
  final String job;
  final String description;
  final List<String> imagePaths;
  final ProgressStatus status;
  final String? notes;
  final String? assignedTo;
  final DateTime? completedDate;
  final String? category;
  final int? estimatedHours;
  final int? actualHours;
  final String? priority;
  final String? supervisor;
  final String? weatherCondition;
  final String? equipmentUsed;
  final String? materialsUsed;
  final String? issuesEncountered;
  final String? resolution;
  final String? nextSteps;

  const ReportItem({
    required this.id,
    required this.date,
    required this.location,
    required this.job,
    required this.description,
    required this.imagePaths,
    this.status = ProgressStatus.berlanjut,
    this.notes,
    this.assignedTo,
    this.completedDate,
    this.category,
    this.estimatedHours,
    this.actualHours,
    this.priority,
    this.supervisor,
    this.weatherCondition,
    this.equipmentUsed,
    this.materialsUsed,
    this.issuesEncountered,
    this.resolution,
    this.nextSteps,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toUtc().toIso8601String(),
        'location': location,
        'job': job,
        'description': description,
        'imagePaths': imagePaths,
        'status': status.toString(),
        'notes': notes,
        'assignedTo': assignedTo,
        'completedDate': completedDate?.toUtc().toIso8601String(),
        'category': category,
        'estimatedHours': estimatedHours,
        'actualHours': actualHours,
        'priority': priority,
        'supervisor': supervisor,
        'weatherCondition': weatherCondition,
        'equipmentUsed': equipmentUsed,
        'materialsUsed': materialsUsed,
        'issuesEncountered': issuesEncountered,
        'resolution': resolution,
        'nextSteps': nextSteps,
      };

  factory ReportItem.fromJson(Map<String, dynamic> json) {
    return ReportItem(
      id: json['id'] ?? '',
      date: json['date'] != null
          ? ReportTime.parse(json['date'])
          : DateTime.now(),
      location: json['location'] ?? '',
      job: json['job'] ?? json['description'] ?? '',
      description: json['description'] ?? json['job'] ?? '',
      imagePaths: List<String>.from(json['imagePaths'] ?? []),
      status: _parseProgressStatus(json['status']?.toString() ?? ''),
      notes: json['notes'],
      assignedTo: json['assignedTo'],
      completedDate: json['completedDate'] != null
          ? ReportTime.parse(json['completedDate'])
          : null,
      category: json['category'],
      estimatedHours: json['estimatedHours'],
      actualHours: json['actualHours'],
      priority: json['priority'],
      supervisor: json['supervisor'],
      weatherCondition: json['weatherCondition'],
      equipmentUsed: json['equipmentUsed'],
      materialsUsed: json['materialsUsed'],
      issuesEncountered: json['issuesEncountered'],
      resolution: json['resolution'],
      nextSteps: json['nextSteps'],
    );
  }

  ReportItem copyWith({
    String? id,
    DateTime? date,
    String? location,
    String? job,
    String? description,
    List<String>? imagePaths,
    ProgressStatus? status,
    String? notes,
    String? assignedTo,
    DateTime? completedDate,
    String? category,
    int? estimatedHours,
    int? actualHours,
    String? priority,
    String? supervisor,
    String? weatherCondition,
    String? equipmentUsed,
    String? materialsUsed,
    String? issuesEncountered,
    String? resolution,
    String? nextSteps,
  }) {
    return ReportItem(
      id: id ?? this.id,
      date: date ?? this.date,
      location: location ?? this.location,
      job: job ?? this.job,
      description: description ?? this.description,
      imagePaths: imagePaths ?? this.imagePaths,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      assignedTo: assignedTo ?? this.assignedTo,
      completedDate: completedDate ?? this.completedDate,
      category: category ?? this.category,
      estimatedHours: estimatedHours ?? this.estimatedHours,
      actualHours: actualHours ?? this.actualHours,
      priority: priority ?? this.priority,
      supervisor: supervisor ?? this.supervisor,
      weatherCondition: weatherCondition ?? this.weatherCondition,
      equipmentUsed: equipmentUsed ?? this.equipmentUsed,
      materialsUsed: materialsUsed ?? this.materialsUsed,
      issuesEncountered: issuesEncountered ?? this.issuesEncountered,
      resolution: resolution ?? this.resolution,
      nextSteps: nextSteps ?? this.nextSteps,
    );
  }
}

ProgressStatus _parseProgressStatus(String status) {
  final clean = status.replaceAll('ProgressStatus.', '').toLowerCase().trim();
  switch (clean) {
    case 'done':
    case 'selesai':
    case 'completed':
    case 'deployed':
      return ProgressStatus.done;
    case 'berlanjut':
    case 'inprogress':
    case 'in_progress':
    case 'dalam proses':
    case 'intesting':
    case 'inreview':
      return ProgressStatus.berlanjut;
    case 'reschedule':
    case 'pending':
    case 'menunggu':
    case 'notstarted':
    case 'onhold':
    case 'readyforreview':
    case 'readyfortesting':
    case 'readyfordeployment':
      return ProgressStatus.reschedule;
    case 'cancel':
    case 'cancelled':
    case 'dibatalkan':
    case 'blocked':
    case 'needsattention':
    case 'archived':
      return ProgressStatus.cancel;
    default:
      return ProgressStatus.berlanjut;
  }
}

// Extension for ProgressStatus to get display text and color
extension ProgressStatusExtension on ProgressStatus {
  String get displayName {
    switch (this) {
      case ProgressStatus.done:
        return 'Done';
      case ProgressStatus.berlanjut:
        return 'Berlanjut';
      case ProgressStatus.reschedule:
        return 'Reschedule';
      case ProgressStatus.cancel:
        return 'Cancel';
    }
  }

  Color get color {
    switch (this) {
      case ProgressStatus.done:
        return Colors.green;
      case ProgressStatus.berlanjut:
        return Colors.blue;
      case ProgressStatus.reschedule:
        return Colors.orange;
      case ProgressStatus.cancel:
        return Colors.red;
    }
  }
}
