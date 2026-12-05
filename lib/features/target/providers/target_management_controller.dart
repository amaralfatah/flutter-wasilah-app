import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sararia_portfolio/core/errors/app_exceptions.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/allocation_target.dart';
import 'package:sararia_portfolio/features/portfolio/data/models/asset.dart';
import 'package:sararia_portfolio/features/portfolio/providers/portfolio_providers.dart';

final targetManagementControllerProvider =
    AsyncNotifierProvider<TargetManagementController, void>(
      TargetManagementController.new,
    );

class TargetManagementController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> saveTarget({
    required AssetCategory category,
    required double targetPercentage,
  }) async {
    if (targetPercentage < 0 || targetPercentage > 100) {
      throw const InvalidTargetPercentageException();
    }

    final existingTargets = await ref.read(allocationTargetProvider.future);
    final otherTotal = existingTargets
        .where((target) => target.category != category)
        .fold<double>(0, (sum, target) => sum + target.targetPercentage);
    // Toleransi pembulatan desimal: 0,2 + 83,9 + 15,9 tidak boleh ditolak.
    if (otherTotal + targetPercentage > 100 + 1e-9) {
      throw const TargetPercentageExceededException();
    }

    state = const AsyncLoading();

    try {
      await ref
          .read(portfolioRepositoryProvider)
          .saveAllocationTarget(
            AllocationTarget(
              id: allocationTargetIdOf(category),
              category: category,
              targetPercentage: targetPercentage,
            ),
          );
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  Future<void> deleteTarget(String targetId) async {
    state = const AsyncLoading();

    try {
      await ref
          .read(portfolioRepositoryProvider)
          .deleteAllocationTarget(targetId);
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }
}
