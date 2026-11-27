import 'dart:convert';

import 'package:sqflite/sqflite.dart' as sqflite;

import 'package:invenman/models/installment_payment.dart';
import 'package:invenman/models/installment_plan.dart';
import 'package:invenman/models/sale_record.dart';

import 'package:invenman/app/core/app_exception.dart';
import 'package:invenman/app/core/money_utils.dart';
import 'package:invenman/app/core/domain_constants.dart';
import 'package:invenman/app/core/date_time_utils.dart';
import 'package:invenman/app/core/installment_calculator.dart';

import 'package:invenman/services/database/app_database.dart';
import 'package:invenman/services/installment/installment_ledger.dart';
import 'package:invenman/services/repositories/history_repository.dart';

class InstallmentDocumentSyncResult {
  final int saleRecordId;
  final int? installmentPlanId;
  final List<String> imagePaths;

  const InstallmentDocumentSyncResult({
    required this.saleRecordId,
    required this.installmentPlanId,
    required this.imagePaths,
  });
}

class InstallmentRepository {
  const InstallmentRepository._();

  static List<String> normalizeInstallmentImages(List<String> paths) {
    final seen = <String>{};
    final cleaned = <String>[];

    for (final raw in paths) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      if (seen.contains(trimmed)) continue;

      seen.add(trimmed);
      cleaned.add(trimmed);
    }

    if (cleaned.length > 5) {
      return cleaned.take(5).toList();
    }

    return cleaned;
  }

  static Future<int> createInstallmentPlanForSaleTxn(
    sqflite.Transaction txn, {
    required int saleRecordId,
    required SaleRecord sale,
    required double downPayment,
  }) async {
    if (sale.installmentMonths == null || sale.installmentMonths! <= 0) {
      throw const AppException.validation(
        code: 'installment_plan_missing_duration',
        message: 'Installment duration is required for installment plans.',
      );
    }

    final now = InstallmentCalculator.nowUtc();
    final totalAmount = MoneyUtils.round(sale.sellPrice * sale.quantitySold);
    final normalizedDownPayment = MoneyUtils.round(downPayment);

    if (normalizedDownPayment < 0) {
      throw const AppException.validation(
        code: 'installment_plan_invalid_down_payment',
        message: 'Down payment cannot be negative.',
      );
    }

    if (normalizedDownPayment >= totalAmount) {
      throw const AppException.validation(
        code: 'installment_plan_down_payment_too_high',
        message: 'Down payment must be less than total sale amount.',
      );
    }

    final financedAmount = MoneyUtils.round(
      totalAmount - normalizedDownPayment,
    );
    final durationMonths = sale.installmentMonths!;
    final scheduleAmounts =
        InstallmentCalculator.buildWholeNumberScheduleAmounts(
          financedAmount,
          durationMonths,
        );

    final monthlyAmount = scheduleAmounts.isNotEmpty
        ? scheduleAmounts.first
        : 0.0;

    // Schedule from the local calendar day of the sale, so a sale made after
    // local midnight but before UTC midnight is not dated a day early.
    final scheduleAnchor = DateTimeUtils.dateOnlyUtc(sale.soldAt.toLocal());
    final nextDueDate = InstallmentCalculator.addMonths(scheduleAnchor, 1);
    final normalizedImages = normalizeInstallmentImages(
      sale.installmentImagePaths,
    );

    final planId = await txn.insert('installment_plans', {
      'sale_record_id': saleRecordId,
      'item_name': sale.itemName,
      'category': sale.category,
      'customer_name': sale.customerName,
      'customer_phone': sale.customerPhone,
      'customer_address': sale.customerAddress,
      'image_paths_json': jsonEncode(normalizedImages),
      'total_amount': totalAmount,
      'down_payment': normalizedDownPayment,
      'financed_amount': financedAmount,
      'duration_months': durationMonths,
      'monthly_amount': monthlyAmount,
      'start_date': sale.soldAt.toIso8601String(),
      'next_due_date': nextDueDate.toIso8601String(),
      'paid_months': 0,
      'remaining_months': durationMonths,
      'total_paid': normalizedDownPayment,
      'remaining_balance': financedAmount,
      'status': InstallmentPlanStatuses.active,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    for (int i = 0; i < durationMonths; i++) {
      final dueDate = InstallmentCalculator.addMonths(scheduleAnchor, i + 1);
      final amountDue = scheduleAmounts[i];

      final status = InstallmentLedger.paymentRowStatus(
        dueDate: dueDate,
        amountDue: amountDue,
        amountPaid: 0,
      );

      await txn.insert('installment_payments', {
        'installment_plan_id': planId,
        'installment_number': i + 1,
        'due_date': dueDate.toIso8601String(),
        'paid_date': null,
        'amount_due': amountDue,
        'amount_paid': 0.0,
        'status': status,
        'note': null,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      });
    }

    await HistoryRepository.logHistory(
      itemName: sale.itemName,
      action: 'Installment',
      details:
          'Plan created: $durationMonths month(s), Total: ${MoneyUtils.text(totalAmount)}, Down Payment: ${MoneyUtils.text(normalizedDownPayment)}, Financed: ${MoneyUtils.text(financedAmount)}, Monthly approx: ${MoneyUtils.text(monthlyAmount)}, Installment Docs: ${normalizedImages.length}',
      executor: txn,
    );

    await InstallmentLedger.recalculatePlanTxn(txn, planId);
    return planId;
  }

  static Future<List<InstallmentPlan>> fetchInstallmentPlans({
    String sortBy = 'next_due_asc',
  }) async {
    await InstallmentLedger.refreshOpenPlans();

    final dbClient = await AppDatabase.db;

    String orderBy;
    switch (sortBy) {
      case 'next_due_desc':
        orderBy = 'next_due_date IS NULL, next_due_date DESC, updated_at DESC';
        break;
      case 'customer':
        orderBy = 'customer_name COLLATE NOCASE ASC, updated_at DESC';
        break;
      case 'item':
        orderBy = 'item_name COLLATE NOCASE ASC, updated_at DESC';
        break;
      case 'status':
        orderBy = 'status ASC, next_due_date IS NULL, next_due_date ASC';
        break;
      case 'latest':
        orderBy = 'created_at DESC';
        break;
      case 'next_due_asc':
      default:
        orderBy = 'next_due_date IS NULL, next_due_date ASC, updated_at DESC';
        break;
    }

    final maps = await dbClient.query('installment_plans', orderBy: orderBy);

    return maps.map(InstallmentPlan.fromMap).toList();
  }

  static Future<InstallmentPlan?> fetchInstallmentPlanById(int id) async {
    await InstallmentLedger.refreshPlan(id);

    final dbClient = await AppDatabase.db;

    final maps = await dbClient.query(
      'installment_plans',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return InstallmentPlan.fromMap(maps.first);
  }

  static Future<InstallmentPlan?> fetchInstallmentPlanBySaleRecordId(
    int saleRecordId,
  ) async {
    final dbClient = await AppDatabase.db;

    final idRows = await dbClient.query(
      'installment_plans',
      columns: ['id'],
      where: 'sale_record_id = ?',
      whereArgs: [saleRecordId],
      limit: 1,
    );
    final planId = idRows.isEmpty ? null : idRows.first['id'] as int?;
    if (planId == null) return null;
    await InstallmentLedger.refreshPlan(planId);

    final maps = await dbClient.query(
      'installment_plans',
      where: 'sale_record_id = ?',
      whereArgs: [saleRecordId],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return InstallmentPlan.fromMap(maps.first);
  }

  static Future<List<InstallmentPayment>> fetchInstallmentPayments(
    int installmentPlanId,
  ) async {
    await InstallmentLedger.refreshPlan(installmentPlanId);

    final dbClient = await AppDatabase.db;

    final maps = await dbClient.query(
      'installment_payments',
      where: 'installment_plan_id = ?',
      whereArgs: [installmentPlanId],
      orderBy: 'installment_number ASC',
    );

    return maps.map(InstallmentPayment.fromMap).toList();
  }

  /// All payment rows grouped by plan, in one query. Callers are expected to
  /// have refreshed statuses already (fetchInstallmentPlans does).
  static Future<Map<int, List<InstallmentPayment>>>
  fetchPaymentsGroupedByPlan() async {
    final dbClient = await AppDatabase.db;

    final maps = await dbClient.query(
      'installment_payments',
      orderBy: 'installment_plan_id ASC, installment_number ASC',
    );

    final grouped = <int, List<InstallmentPayment>>{};
    for (final map in maps) {
      final payment = InstallmentPayment.fromMap(map);
      grouped.putIfAbsent(payment.installmentPlanId, () => []).add(payment);
    }
    return grouped;
  }

  static Future<InstallmentDocumentSyncResult> syncInstallmentDocumentsTxn(
    sqflite.Transaction txn, {
    required int saleRecordId,
    required List<String> imagePaths,
  }) async {
    final nowIso = InstallmentCalculator.nowUtc().toIso8601String();
    final normalizedImages = normalizeInstallmentImages(imagePaths);
    final encodedImages = jsonEncode(normalizedImages);

    final saleMaps = await txn.query(
      'sale_records',
      where: 'id = ?',
      whereArgs: [saleRecordId],
      limit: 1,
    );

    if (saleMaps.isEmpty) {
      throw const AppException.notFound(
        code: 'sale_record_not_found',
        message: 'Sale record not found.',
      );
    }

    final sale = SaleRecord.fromMap(saleMaps.first);

    if (!sale.isInstallment) {
      throw const AppException.validation(
        code: 'installment_documents_non_installment_sale',
        message: 'Only installment sales can have installment documents.',
      );
    }

    await txn.update(
      'sale_records',
      {'installment_image_paths_json': encodedImages},
      where: 'id = ?',
      whereArgs: [saleRecordId],
    );

    final planMaps = await txn.query(
      'installment_plans',
      columns: ['id'],
      where: 'sale_record_id = ?',
      whereArgs: [saleRecordId],
      limit: 1,
    );

    int? installmentPlanId;

    if (planMaps.isNotEmpty) {
      installmentPlanId = planMaps.first['id'] as int?;
      if (installmentPlanId != null) {
        await txn.update(
          'installment_plans',
          {'image_paths_json': encodedImages, 'updated_at': nowIso},
          where: 'id = ?',
          whereArgs: [installmentPlanId],
        );
      }
    }

    await HistoryRepository.logHistory(
      itemName: sale.itemName,
      action: 'Installment Documents Updated',
      details:
          'Installment Documents Updated. Count: ${normalizedImages.length}',
      executor: txn,
    );

    return InstallmentDocumentSyncResult(
      saleRecordId: saleRecordId,
      installmentPlanId: installmentPlanId,
      imagePaths: normalizedImages,
    );
  }
}
