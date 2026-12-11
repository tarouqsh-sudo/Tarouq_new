import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:tarouq/app/features/withdraw/local/withdraw_method_item_widget.dart';
import 'package:tarouq/app/features/withdraw/model/withdraw_model.dart';

import '../../../../core/utils/app_constants.dart';
import '../../../global/widgets/texts.dart';

class SelectWithdrawMethodSection extends StatefulWidget {
  final void Function(WithdrawalMethod withdrawalMethod) onSelectMethod;
  final List<WithdrawalMethod> methods;
  const SelectWithdrawMethodSection(
      {super.key, required this.onSelectMethod, required this.methods});

  @override
  State<SelectWithdrawMethodSection> createState() =>
      _SelectWithdrawMethodSectionState();
}

class _SelectWithdrawMethodSectionState
    extends State<SelectWithdrawMethodSection> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Texts.headlineMedium('طرق التحويل'),
        SizedBox(
          height: 1.5.h,
        ),
        ...List.generate(
          widget.methods.length,
          (index) {
            return InkWell(
              onTap: () {
                _selectedIndex = index;
                setState(() {});
                widget.onSelectMethod(widget.methods[index]);
              },
              child: WithdrawMethodItemWidget(
                  withdrawalMethod: widget.methods[index],
                  index: index,
                  selectedIndex: _selectedIndex),
            );
          },
        )
      ],
    );
  }
}
