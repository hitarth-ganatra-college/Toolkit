import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/dao/group_dao.dart';
import '../core/database/database_helper.dart';
import '../models/task_group.dart';

// ──────────────────────────── DAO Provider ────────────────────────────

final groupDaoProvider = Provider<GroupDao>((ref) {
  return GroupDao(DatabaseHelper.instance);
});

// ──────────────────────────── State ────────────────────────────

class GroupNotifier extends AsyncNotifier<List<TaskGroup>> {
  late GroupDao _dao;

  @override
  Future<List<TaskGroup>> build() async {
    _dao = ref.read(groupDaoProvider);
    await _dao.insertDefaults();
    return _dao.getAll();
  }

  Future<void> add(TaskGroup group) async {
    await _dao.insert(group);
    ref.invalidateSelf();
  }

  Future<void> updateGroup(TaskGroup group) async {
    await _dao.update(group);
    ref.invalidateSelf();
  }

  Future<void> delete(String id) async {
    await _dao.delete(id);
    ref.invalidateSelf();
  }

  Future<void> reorder(List<String> orderedIds) async {
    await _dao.updateSortOrders(orderedIds);
    ref.invalidateSelf();
  }
}

final groupProvider =
    AsyncNotifierProvider<GroupNotifier, List<TaskGroup>>(GroupNotifier.new);

// ──────────────────────────── Convenience Selectors ────────────────────────────

final groupByIdProvider = Provider.family<TaskGroup?, String>((ref, id) {
  return ref.watch(groupProvider).valueOrNull
      ?.firstWhere((g) => g.id == id, orElse: () => TaskGroup(
            id: id,
            name: 'Unknown',
            colorValue: 0xFF9E9E9E,
            iconCodePoint: 0xe318, // list icon
            createdAt: DateTime.now(),
          ));
});
