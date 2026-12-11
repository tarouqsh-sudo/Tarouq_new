import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/group/local/gift_item_widget.dart';
import 'package:tarouq/app/features/packages/cubit/packages_cubit.dart';
import 'package:tarouq/app/features/packages/model/package_model.dart';
import 'package:tarouq/app/features/profile/cubit/profile_cubit.dart';
import 'package:tarouq/app/features/subscription/model/subscription_plans.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/divider_with_centered_text.dart';
import 'package:tarouq/app/global/widgets/paginated_list_view.dart';
import 'package:tarouq/app/global/widgets/small_button_with_icon.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_assets.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import 'package:tarouq/core/utils/easy_loading_config.dart';
import 'package:tarouq/core/utils/launch_util.dart';

class PackagesBottomSheet extends StatefulWidget {
  final int userDiamonds;
  const PackagesBottomSheet({super.key, required this.userDiamonds});

  @override
  State<PackagesBottomSheet> createState() => _PackagesBottomSheetState();
}

class _PackagesBottomSheetState extends State<PackagesBottomSheet> {
  PackageModel? selectedPackage;
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  final Map<String, ProductDetails> _productsById = {};
  final Map<String, PackageModel> _packagesByProductId = {};
  Set<String> _loadedProductIds = {};
  bool _iapAvailable = false;
  bool _iapLoading = false;

  @override
  void initState() {
    super.initState();
    context.read<PackageCubit>().fetchPackages(refresh: true);
    if (Platform.isIOS) {
      _initIap();
    }
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initIap() async {
    final available = await _inAppPurchase.isAvailable();
    if (!mounted) return;
    setState(() => _iapAvailable = available);
    _purchaseSubscription ??= _inAppPurchase.purchaseStream.listen(
      _onPurchaseUpdated,
      onDone: () => _purchaseSubscription?.cancel(),
      onError: (error) {
        if (!mounted) return;
        AppDialogs.failedDialog(context, contentText: error.toString());
      },
    );
  }

  String _iapProductIdForPackage(PackageModel package) {
    log('package_${package.id}');
    return 'package_${package.id}';
  }

  Future<void> _loadIapProducts(List<PackageModel> packages) async {
    if (!_iapAvailable || packages.isEmpty) return;
    final productIds = packages.map(_iapProductIdForPackage).toSet();
    if (_iapLoading || setEquals(productIds, _loadedProductIds)) return;

    setState(() {
      _iapLoading = true;
      _loadedProductIds = productIds;
    });
    final response = await _inAppPurchase.queryProductDetails(productIds);
    log('response');
    log(response.toString());
    log('response.productDetails');
    log(response.productDetails.toString());
    log('response.error');
    log(response.error?.message ?? '');
    if (!mounted) return;

    if (response.error != null) {
      setState(() => _iapLoading = false);
      AppDialogs.failedDialog(context, contentText: response.error?.message);
      return;
    }

    _productsById
      ..clear()
      ..addEntries(
        response.productDetails.map((product) => MapEntry(product.id, product)),
      );
    _packagesByProductId
      ..clear()
      ..addEntries(
        packages.map(
          (package) => MapEntry(_iapProductIdForPackage(package), package),
        ),
      );
    setState(() => _iapLoading = false);
  }

  Future<void> _handleIapPurchase(PackageModel package) async {
    final productId = _iapProductIdForPackage(package);
    final product = _productsById[productId];
    if (product == null) {
      AppDialogs.failedDialog(context, contentText: 'المنتج غير متوفر حالياً');
      return;
    }
    final purchaseParam = PurchaseParam(productDetails: product);
    await _inAppPurchase.buyConsumable(
      purchaseParam: purchaseParam,
      autoConsume: true,
    );
  }

  Future<void> _finalizeIapPurchase(PackageModel package) async {
    if (!mounted) return;
    context.read<ProfileCubit>().fetchProfile();
    AppSnackbars.showSnackBar(context, 'تم تحديث رصيدك بنجاح', primaryColor);
    context.pop();
  }

  Future<void> _onPurchaseUpdated(
      List<PurchaseDetails> purchaseDetailsList) async {
    for (final purchaseDetails in purchaseDetailsList) {
      if (!mounted) return;
      switch (purchaseDetails.status) {
        case PurchaseStatus.pending:
          Loader.show();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          Loader.dismiss();
          final matchedPackage =
              _packagesByProductId[purchaseDetails.productID];
          if (matchedPackage == null) {
            AppDialogs.failedDialog(context, contentText: 'المنتج غير معروف');
            break;
          }
          final isVerified =
              await context.read<PackageCubit>().verifyIosPackagePurchase(
                    packageId: matchedPackage.id,
                    productId: purchaseDetails.productID,
                    receipt:
                        purchaseDetails.verificationData.serverVerificationData,
                    transactionId: purchaseDetails.purchaseID,
                  );
          if (isVerified) {
            await _finalizeIapPurchase(matchedPackage);
            if (purchaseDetails.pendingCompletePurchase) {
              await _inAppPurchase.completePurchase(purchaseDetails);
            }
          }
          break;
        case PurchaseStatus.error:
          Loader.dismiss();
          AppDialogs.failedDialog(context,
              contentText:
                  purchaseDetails.error?.message ?? 'فشلت عملية الشراء');
          if (purchaseDetails.pendingCompletePurchase) {
            await _inAppPurchase.completePurchase(purchaseDetails);
          }
          break;
        case PurchaseStatus.canceled:
          Loader.dismiss();
          if (purchaseDetails.pendingCompletePurchase) {
            await _inAppPurchase.completePurchase(purchaseDetails);
          }
          break;
      }
    }
  }

  Future<PaymentMethodModel?> _showPaymentMethodsDialog(
      List<PaymentMethodModel> methods) {
    return showDialog<PaymentMethodModel>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Texts.headlineSmall('اختر طريقة الدفع'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: methods.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final method = methods[index];
                return ListTile(
                  leading: method.imageUrl.isNotEmpty
                      ? Image.network(method.imageUrl, width: 32, height: 32)
                      : null,
                  title: Text(method.paymentMethodAr),
                  subtitle: Text(method.paymentMethodEn),
                  onTap: () => Navigator.of(context).pop(method),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _showRefreshPackagesDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: Texts.headlineSmall('إتمام عملية الدفع'),
          content: Texts.small(
              'قمنا بفتح صفحة الدفع لك. إذا انتهيت من الدفع اضغط على \"تحديث الرصيد\" لتحديث رصيد الجواهر، وإذا لم تكمل الدفع اضغط إلغاء.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('تحديث الرصيد'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      context.read<ProfileCubit>().fetchProfile();
      context.pop();
      AppSnackbars.showSnackBar(context, 'تم تحديث رصيدك بنجاح', primaryColor);
    }
  }

  Future<void> _handlePackagePayment(PackageModel package) async {
    final cubit = context.read<PackageCubit>();

    try {
      final initResult = await cubit.initPackagePayment(package.id);
      if (initResult == null || initResult.paymentMethods.isEmpty) {
        return;
      }

      final selectedMethod =
          await _showPaymentMethodsDialog(initResult.paymentMethods);
      if (selectedMethod == null) return;

      final paymentUrl = await cubit.executePackagePayment(
        packageId: package.id,
        paymentMethodId: selectedMethod.paymentMethodId,
      );
      if (paymentUrl == null) return;

      await launchURL(paymentUrl);
      await _showRefreshPackagesDialog();
    } catch (e) {
      AppDialogs.failedDialog(context, contentText: e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.5,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, controller) {
        return BlocListener<PackageCubit, PackageState>(
          listener: (context, state) {
            state.getpaymentIntentStatus == Status.loading ||
                    state.purchaseStatus == Status.loading ||
                    state.iapStatus == Status.loading
                ? Loader.show()
                : Loader.dismiss();

            if (state.purchaseStatus == Status.failed ||
                state.getpaymentIntentStatus == Status.failed ||
                state.iapStatus == Status.failed) {
              AppDialogs.failedDialog(context, networkError: state.error);
            }
          },
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 3.w, vertical: 1.h),
              decoration: const BoxDecoration(color: whiteColor),
              child: BlocBuilder<PackageCubit, PackageState>(
                builder: (context, state) {
                  if (Platform.isIOS && state.items.isNotEmpty) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        _loadIapProducts(state.items);
                      }
                    });
                  }
                  final canPay = selectedPackage != null &&
                      (!Platform.isIOS ||
                          (_iapAvailable &&
                              _productsById.isNotEmpty &&
                              !_iapLoading));
                  return Stack(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Texts.headlineLarge(
                            'يمكنك اعادة شحن الجواهر الخاصة بك.',
                          ),
                          SizedBox(
                            width: 30.w,
                            child: SmallButtonWithIcon(
                              title: "لديك ${widget.userDiamonds}",
                              foregroundColor: primaryColor,
                              backgroundColor: whiteColor,
                              icon: const Icon(Icons.diamond,
                                  color: primaryColor),
                              onPressed: () {},
                            ),
                          ),
                          const DividerWithCenteredText(text: 'الباقات'),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final availableWidth = constraints.maxWidth;
                                final crossAxisCount = availableWidth < 340
                                    ? 2
                                    : (availableWidth < 380 ? 3 : 4);
                                return PaginatedList<PackageModel>(
                                  scrollController: controller,
                                  state: state,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    childAspectRatio: 0.85,
                                    crossAxisSpacing: 4,
                                    mainAxisSpacing: 4,
                                  ),
                                  listType: PaginatedListType.grid,
                                  onFetch: ({bool refresh = false}) async =>
                                      context
                                          .read<PackageCubit>()
                                          .fetchPackages(refresh: true),
                                  itemBuilder: (_, package, index) =>
                                      BottomSheetCard(
                                    icon: SvgPicture.asset(AppAssets.moneyIcon,
                                        width: 28, height: 28),
                                    title: 'باقة',
                                    subtitle: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Texts.xSmall(
                                              "${package.diamonds.toString()} ",
                                              color: whiteColor),
                                          const Icon(Icons.diamond_outlined,
                                              color: whiteColor, size: 14),
                                          Texts.xSmall(
                                              " ب ${_productsById[_iapProductIdForPackage(package)]?.price ?? package.price}",
                                              color: whiteColor),
                                        ],
                                      ),
                                    ),
                                    withGradient: true,
                                    isSelected:
                                        selectedPackage?.id == package.id,
                                    onTap: () {
                                      setState(() {
                                        selectedPackage =
                                            selectedPackage?.id == package.id
                                                ? null
                                                : package;
                                      });
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      Visibility(
                        visible: state.items.isNotEmpty,
                        child: Positioned(
                          bottom: 0,
                          left: 5.w,
                          right: 5.w,
                          child: Button(
                              text: "دفع",
                              onPressed: !canPay
                                  ? null
                                  : () => Platform.isIOS
                                      ? _handleIapPurchase(selectedPackage!)
                                      : _handlePackagePayment(
                                          selectedPackage!,
                                        )),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
