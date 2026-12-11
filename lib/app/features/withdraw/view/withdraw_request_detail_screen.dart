import 'package:cached_network_image/cached_network_image.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/withdraw/cubit/withdraw_cubit.dart';
import 'package:tarouq/app/features/withdraw/model/request_withdraw_dto.dart';
import 'package:tarouq/app/global/widgets/row_balance_widget.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_model.dart';
import 'package:tarouq/app/features/withdraw/sections/input_amount_section.dart';
import 'package:tarouq/app/global/widgets/button.dart';
import 'package:tarouq/app/global/widgets/custom_scaffold.dart';
import 'package:tarouq/app/global/widgets/input_field.dart';
import 'package:tarouq/app/global/widgets/texts.dart';
import 'package:tarouq/core/base_states/base_states.dart';
import 'package:tarouq/core/extensions/context_shortcuts.dart';
import 'package:tarouq/core/styles/style.dart';
import 'package:tarouq/core/utils/app_constants.dart';
import 'package:tarouq/core/utils/app_dialogs.dart';
import 'package:tarouq/core/utils/app_snackbars.dart';
import '../../../../core/utils/currency_text_input_formatter.dart';
import '../../../../core/utils/easy_loading_config.dart';
import '../sections/select_withdraw_method_section.dart';
import '../../../global/widgets/user_balance_widget.dart';

class WithdrawRequestDetailScreen extends StatefulWidget {
  static const String routeName = '/WithdrawRequestDetailScreen';

  final RequestWithdrawDto requestWithdrawDto;

  const WithdrawRequestDetailScreen(
      {super.key, required this.requestWithdrawDto});

  @override
  State<WithdrawRequestDetailScreen> createState() =>
      _WithdrawRequestDetailScreenState();
}

class _WithdrawRequestDetailScreenState
    extends State<WithdrawRequestDetailScreen> {
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  late List<MethodField> _fieldList;
  Map<String?, TextEditingController> _textControllers = {};

  void _handleSubmit() {
    if (!formKey.currentState!.validate()) return;

    // Update the inputValue for each MethodField directly in the DTO
    for (var field in widget.requestWithdrawDto.methodFields!) {
      field.inputValue = _textControllers[field.inputName]?.text;
    }

    context.read<WithdrawCubit>().requestWithdraw(widget.requestWithdrawDto);
  }

  @override
  void initState() {
    super.initState();
    _fieldList = widget.requestWithdrawDto.methodFields!;

    // Initialize controllers with existing values if any
    for (var field in _fieldList) {
      _textControllers[field.inputName] = TextEditingController(
        text: field.inputValue,
      );
    }
  }

  @override
  void dispose() {
    _textControllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WithdrawCubit, WithdrawState>(
      // listenWhen: (previous, current) =>
      //     previous.requestWithdrawStatus != current.requestWithdrawStatus,
      listener: (context, state) {
        state.requestWithdrawStatus == Status.loading
            ? Loader.show()
            : Loader.dismiss();

        switch (state.requestWithdrawStatus) {
          case Status.loaded:
            context.pop();
            AppSnackbars.showSnackBar(
                context, 'تم تقديم طلب السحب بنجاح', Colors.green);
            break;
          case Status.failed:
            if (state.error != null) {
              AppDialogs.failedDialog(context,
                  contentText: state.error!.toString());
            }
            break;
          default:
        }
      },
      child: CustomScaffold(
        withNavBar: true,
        withAppbar: true,
        body: Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: 9.5.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 2.h),
                  RowBalanceWidget(
                    title: 'سيتم سحب',
                    amount: widget.requestWithdrawDto.diamonds.toString(),
                    isMoney: true,
                  ),
                  SizedBox(
                    height: 1.5.h,
                  ),
                  const Divider(
                    color: sevenColor,
                  ),
                  SizedBox(
                    height: 1.5.h,
                  ),
                  Texts.headlineLarge('ادخل البيانات الخاصة بالحساب'),
                  SizedBox(
                    height: 1.5.h,
                  ),
                  if (_fieldList.isNotEmpty)
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _fieldList.length,
                      padding: EdgeInsets.symmetric(
                        vertical: 2.h,
                        horizontal: 3.w,
                      ),
                      itemBuilder: (context, index) => FieldItemView(
                        methodField: _fieldList[index],
                        textControllers: _textControllers,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'هذا الحقل مطلوب';
                          }
                          return null;
                        },
                      ),
                    ),
                  SizedBox(height: 3.h),
                  Button(
                      text: 'تأكيد',
                      onPressed: () => _handleSubmit(),
                      buttonHight: 6.5.h)
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FieldItemView extends StatelessWidget {
  final MethodField methodField;
  final Map<String?, TextEditingController> textControllers;
  final String? Function(String?)? validator;

  const FieldItemView({
    super.key,
    required this.methodField,
    required this.textControllers,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputField(
            controller: textControllers[methodField.inputName]!,
            hintText: methodField.placeHolder,
            keyboardType: _getType(methodField.inputType),
            validator: validator,
            inputFormatters: [
              if (methodField.inputType == 'phone')
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))
            ]),
        SizedBox(height: 3.h),
      ],
    );
  }

  TextInputType _getType(String? type) {
    switch (type) {
      case 'number':
        return TextInputType.number;
      case 'phone':
        return TextInputType.phone;

      default:
        {
          return TextInputType.text;
        }
    }
  }
}
