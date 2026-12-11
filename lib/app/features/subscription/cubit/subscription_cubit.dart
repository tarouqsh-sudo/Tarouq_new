import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tarouq/app/features/subscription/model/subscription_plans.dart';
import 'package:tarouq/app/features/subscription/repo/subscription_repo.dart';
import 'package:tarouq/core/api/errors/custom_errors.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/database/boxes/user_box.dart';
import 'package:tarouq/core/database/models/user_model.dart';

part 'subscription_state.dart';

class SubscriptionCubit extends Cubit<SubscriptionState> {
  final SubscriptionRepo _repo;
  final UserBox userBox;

  SubscriptionCubit(this._repo, this.userBox)
      : super(const SubscriptionState());

  Future<void> fetchPlans() async {
    try {
      emit(const SubscriptionState(status: Status.loading));
      final plans = await _repo.fetchPlans();
      plans.removeWhere((plan) =>
          plan.cost ==
          0); //remove free plan as we handle it manually in trailInfoScreen
      emit(state.copyWith(status: Status.loaded, plans: plans));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          status: Status.failed, error: e is CustomDioException ? e : null));
    }
  }

  // Future<String?> getPaymentIntent(int planId) async {
  //   try {
  //     emit(state.copyWith(getpaymentIntentStatus: Status.loading));
  //     final clientSecret = await _repo.getPaymentIntent(planId);
  //     emit(state.copyWith(getpaymentIntentStatus: Status.loaded));
  //     return clientSecret;
  //   } catch (e) {
  //     log(e.toString());
  //     emit(state.copyWith(
  //         getpaymentIntentStatus: Status.failed,
  //         error: e is CustomDioException ? e : null));
  //     return null;
  //   }
  // }

  Future<SubscriptionInitResult?> initSubscription(int planId) async {
    try {
      emit(state.copyWith(getpaymentIntentStatus: Status.loading));
      final result = await _repo.initSubscription(planId);
      emit(state.copyWith(getpaymentIntentStatus: Status.loaded));
      return result;
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          getpaymentIntentStatus: Status.failed,
          error: e is CustomDioException ? e : null));
      return null;
    }
  }

  Future<String?> executeSubscriptionPayment(
      {required int paymentMethodId,
      required int userSubscriptionId}) async {
    try {
      emit(state.copyWith(getpaymentIntentStatus: Status.loading));
      final paymentUrl = await _repo.executeSubscriptionPayment(
          paymentMethodId: paymentMethodId,
          userSubscriptionId: userSubscriptionId);
      emit(state.copyWith(getpaymentIntentStatus: Status.loaded));
      return paymentUrl;
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          getpaymentIntentStatus: Status.failed,
          error: e is CustomDioException ? e : null));
      return null;
    }
  }

  // Future<void> subscribe({required int planId, String? paymentIntentId}) async {
  //   try {
  //     emit(state.copyWith(subscriptionStatus: Status.loading));
  //     var subscriptionModel = await _repo.subscribe(
  //         planId: planId, paymentIntentId: paymentIntentId);
  //     UserModel updatedUser = userBox.getUser()!;
  //     updatedUser.subscriptions!.isEmpty
  //         ? updatedUser.subscriptions!.add(subscriptionModel)
  //         : updatedUser.subscriptions![0] = subscriptionModel;
  //     userBox.saveOrUpdateUser(updatedUser);
  //     emit(state.copyWith(subscriptionStatus: Status.loaded));
  //   } catch (e) {
  //     log(e.toString());
  //     emit(state.copyWith(
  //         subscriptionStatus: Status.failed,
  //         error: e is CustomDioException ? e : null));
  //   }
  // }

  Future<void> initFreeTrialSubscription(int planId) async {
    try {
      emit(state.copyWith(subscriptionStatus: Status.loading));
      var subscriptionModel = await _repo.initFreeTrial(planId);
      UserModel updatedUser = userBox.getUser()!;
      _putSubscription(updatedUser, subscriptionModel);
      userBox.saveOrUpdateUser(updatedUser);
      emit(state.copyWith(subscriptionStatus: Status.loaded));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          subscriptionStatus: Status.failed,
          error: e is CustomDioException ? e : null));
    }
  }

  Future<UserModel?> cancelSubscription() async {
    try {
      emit(state.copyWith(cancelStatus: Status.loading));
      final updatedUser = userBox.getUser();
      if (updatedUser != null &&
          updatedUser.subscriptions != null &&
          updatedUser.subscriptions!.isNotEmpty) {
        updatedUser.subscriptions!.remove(updatedUser.currentSubscription);
        userBox.saveOrUpdateUser(updatedUser);
      }
      await _repo.cancelSubscription();
      emit(state.copyWith(cancelStatus: Status.loaded));
      return updatedUser;
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          cancelStatus: Status.failed,
          error: e is CustomDioException ? e : null));
      return null;
    }
  }

  Future<void> checkSubscription() async {
    try {
      emit(state.copyWith(subscriptionStatus: Status.loading));
      var subscriptionModel = await _repo.checkSubscription();
      UserModel updatedUser = userBox.getUser()!;
      _putSubscription(updatedUser, subscriptionModel);
      userBox.saveOrUpdateUser(updatedUser);
      emit(state.copyWith(subscriptionStatus: Status.loaded));
    } catch (e) {
      log(e.toString());
      emit(state.copyWith(
          subscriptionStatus: Status.failed,
          error: e is CustomDioException ? e : null));
    }
  }

  /// Adds [sub] to the cached user's subscriptions, in place of the one
  /// with the same start (the same subscription, fetched again). The list
  /// keeps the others: [UserSubscriptionCheck.currentSubscription] picks.
  void _putSubscription(UserModel user, UserSubscription sub) {
    user.subscriptions!
      ..removeWhere((s) => s.startDate != null && s.startDate == sub.startDate)
      ..add(sub);
  }
}
