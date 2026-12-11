import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/packages/model/package_model.dart';
import 'package:tarouq/app/features/packages/repo/packages_repo.dart';
import 'package:tarouq/app/features/subscription/model/subscription_plans.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/utils/pagination_helper.dart';

part 'packages_state.dart';

class PackageCubit extends Cubit<PackageState> {
  final PackagesRepo repo;
  late final PaginationHelper<PackageModel> _paginationHelper;

  PackageCubit(this.repo) : super(const PackageState()) {
    _paginationHelper = PaginationHelper<PackageModel>(
        (index, data) async => await repo.fetchPackages(page: index));
  }

  Future<void> fetchPackages({bool refresh = false}) async {
    emit(state.copyWith(
        status: Status.loading,
        items: refresh == true ? [] : state.items,
        purchaseStatus: Status.initial));

    try {
      final result = await _paginationHelper.fetchData(refresh: refresh);

      emit(state.copyWith(
          status: Status.loaded,
          items: result.data,
          hasReachedMax: result.hasReachedMax));
    } catch (e) {
      emit(state.copyWith(
          status: Status.failed, error: e is CustomDioException ? e : null));
    }
  }

  Future<SubscriptionInitResult?> initPackagePayment(int packageId) async {
    try {
      emit(state.copyWith(getpaymentIntentStatus: Status.loading));
      final initResult = await repo.initPackagePayment(packageId);
      emit(state.copyWith(getpaymentIntentStatus: Status.loaded));
      return initResult;
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          getpaymentIntentStatus: Status.failed,
          error: e is CustomDioException ? e : null));
      return null;
    }
  }

  Future<String?> executePackagePayment({
    required int packageId,
    required int paymentMethodId,
  }) async {
    try {
      emit(state.copyWith(purchaseStatus: Status.loading));
      final paymentUrl = await repo.executePackagePayment(
        packageId: packageId,
        paymentMethodId: paymentMethodId,
      );
      emit(state.copyWith(purchaseStatus: Status.loaded));
      return paymentUrl;
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          purchaseStatus: Status.failed,
          error: e is CustomDioException ? e : null));
      return null;
    }
  }

  Future<bool> verifyIosPackagePurchase({
    required int packageId,
    required String productId,
    required String receipt,
    String? transactionId,
  }) async {
    try {
      emit(state.copyWith(iapStatus: Status.loading));
      await repo.verifyIosPackagePurchase(
        packageId: packageId,
        productId: productId,
        receipt: receipt,
        transactionId: transactionId,
      );
      emit(state.copyWith(iapStatus: Status.loaded));
      return true;
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          iapStatus: Status.failed, error: e is CustomDioException ? e : null));
      return false;
    }
  }
}
