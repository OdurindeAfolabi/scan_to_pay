import 'package:flutter/material.dart';

import '../config/scan_to_pay_theme.dart';
import '../model/bank_info.dart';
import '../model/scan_result.dart';

/// Default bottom sheet shown after the orchestrator locks on an
/// account number. Host apps that want their own UI should set
/// [ScanToPayTheme.accountSheetBuilder].
class AccountFoundSheet extends StatefulWidget {
  const AccountFoundSheet({
    super.key,
    required this.result,
    required this.theme,
    required this.knownBankNames,
    required this.onConfirm,
    required this.onRescan,
  });

  final ScanResult result;
  final ScanToPayTheme theme;
  final List<String> knownBankNames;
  final ValueChanged<ScanResult> onConfirm;
  final VoidCallback onRescan;

  @override
  State<AccountFoundSheet> createState() => _AccountFoundSheetState();
}

class _AccountFoundSheetState extends State<AccountFoundSheet> {
  late String? _selectedBank = widget.result.bank?.name;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final accountNumber = widget.result.accountNumber;

    return Container(
      decoration: BoxDecoration(
        color: theme.sheetBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: theme.secondaryTextColor.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Account detected',
            style: theme.textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.secondaryTextColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            accountNumber,
            style: theme.textStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
            ).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Bank',
            style: theme.textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: theme.secondaryTextColor,
            ),
          ),
          const SizedBox(height: 6),
          _BankPicker(
            theme: theme,
            knownBankNames: widget.knownBankNames,
            value: _selectedBank,
            onChanged: (name) => setState(() => _selectedBank = name),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: widget.onRescan,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.primaryTextColor,
                    side: BorderSide(
                      color: theme.primaryTextColor.withValues(alpha: 0.24),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Rescan',
                    style: theme.textStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    final result = widget.result.copyWith(
                      bank: _selectedBank == null
                          ? null
                          : BankInfo(
                              name: _selectedBank!,
                              code: widget.result.bank?.name == _selectedBank
                                  ? widget.result.bank?.code
                                  : null,
                            ),
                    );
                    widget.onConfirm(result);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.accentColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Continue',
                    style: theme.textStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BankPicker extends StatelessWidget {
  const _BankPicker({
    required this.theme,
    required this.knownBankNames,
    required this.value,
    required this.onChanged,
  });

  final ScanToPayTheme theme;
  final List<String> knownBankNames;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: knownBankNames.isEmpty
          ? null
          : () async {
              final picked = await showModalBottomSheet<String>(
                context: context,
                backgroundColor: theme.sheetBackgroundColor,
                showDragHandle: true,
                builder: (ctx) => _BankPickerList(
                  theme: theme,
                  names: knownBankNames,
                  selected: value,
                ),
              );
              if (picked != null) onChanged(picked);
            },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value ?? 'Select bank',
                style: theme.textStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: value == null ? theme.secondaryTextColor : theme.primaryTextColor,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: theme.secondaryTextColor,
            ),
          ],
        ),
      ),
    );
  }
}

class _BankPickerList extends StatefulWidget {
  const _BankPickerList({
    required this.theme,
    required this.names,
    required this.selected,
  });

  final ScanToPayTheme theme;
  final List<String> names;
  final String? selected;

  @override
  State<_BankPickerList> createState() => _BankPickerListState();
}

class _BankPickerListState extends State<_BankPickerList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.names
        .where((n) => n.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              style: widget.theme.textStyle(fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Search banks',
                hintStyle: widget.theme
                    .textStyle(fontSize: 14, color: widget.theme.secondaryTextColor),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 320,
              child: ListView.separated(
                itemCount: filtered.length,
                separatorBuilder: (_, __) => Divider(
                  color: Colors.white.withValues(alpha: 0.06),
                  height: 1,
                ),
                itemBuilder: (_, i) {
                  final name = filtered[i];
                  final selected = name == widget.selected;
                  return ListTile(
                    title: Text(
                      name,
                      style: widget.theme.textStyle(
                        fontSize: 15,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected
                            ? widget.theme.accentColor
                            : widget.theme.primaryTextColor,
                      ),
                    ),
                    trailing: selected
                        ? Icon(Icons.check_rounded,
                            color: widget.theme.accentColor)
                        : null,
                    onTap: () => Navigator.of(context).pop(name),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
