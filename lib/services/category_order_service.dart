import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'logging/app_logger.dart';

/// Service responsible for persisting and retrieving user-defined category display order.
class CategoryOrderService {
  static List<String>? _cachedOrder;

  /// Incremented whenever the persisted category order changes so mounted
  /// widgets (such as `TemplatesScreen`) rebuild with the updated order after
  /// a backup restore or reorder.
  static final ValueNotifier<int> orderVersion = ValueNotifier<int>(0);

  /// Loads the persisted category order (list of category/template IDs).
  static Future<List<String>> loadOrder() async {
    if (_cachedOrder != null) {
      return List<String>.from(_cachedOrder!);
    }
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/category_order.json');
      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> jsonList = jsonDecode(content);
        _cachedOrder = jsonList.map((e) => e.toString()).toList();
        return List<String>.from(_cachedOrder!);
      }
    } catch (e, st) {
      AppLogger.error('CategoryOrderService', 'loadOrder failed', e, st);
    }
    return _cachedOrder ?? [];
  }

  /// Synchronously returns the currently cached order.
  static List<String> get cachedOrder =>
      _cachedOrder != null ? List<String>.from(_cachedOrder!) : [];

  /// Sets cached order in memory for tests without requiring filesystem access.
  static void setOrderForTest(List<String>? order) {
    _cachedOrder = order != null ? List<String>.from(order) : null;
    orderVersion.value++;
  }

  /// Persists the custom category order to disk and updates in-memory cache.
  static Future<void> saveOrder(List<String> order) async {
    _cachedOrder = List<String>.from(order);
    orderVersion.value++;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/category_order.json');
      await file.writeAsString(jsonEncode(order));
    } catch (e, st) {
      AppLogger.error('CategoryOrderService', 'saveOrder failed', e, st);
    }
  }

  /// Sorts a list of items (e.g. Templates) according to the user-defined order.
  /// Any templates not present in [order] appear at the end in their original relative order.
  static List<T> sortTemplates<T>({
    required List<T> templates,
    required String Function(T) getId,
    List<String>? order,
  }) {
    final effectiveOrder = order ?? _cachedOrder;
    if (effectiveOrder == null || effectiveOrder.isEmpty) {
      return templates;
    }
    final orderMap = <String, int>{};
    for (int i = 0; i < effectiveOrder.length; i++) {
      orderMap[effectiveOrder[i]] = i;
    }
    final sorted = List<T>.from(templates);
    sorted.sort((a, b) {
      final idA = getId(a);
      final idB = getId(b);
      final indexA = orderMap[idA] ?? 999999;
      final indexB = orderMap[idB] ?? 999999;
      if (indexA != indexB) {
        return indexA.compareTo(indexB);
      }
      return 0;
    });
    return sorted;
  }

  @visibleForTesting
  static void setCacheForTesting(List<String>? order) {
    _cachedOrder = order != null ? List<String>.from(order) : null;
    orderVersion.value++;
  }
}
