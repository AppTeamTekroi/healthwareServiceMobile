import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../ui/color/appColor.dart';

class SpareDispositionResult {
  final int usedQty;
  final int holdQty;
  final int returnQty;
  final String serialIn;
  final String serialOut;
  final String remark;

  const SpareDispositionResult({
    required this.usedQty,
    required this.holdQty,
    required this.returnQty,
    this.serialIn = '',
    this.serialOut = '',
    this.remark = '',
  });
}

/// Used + Hold + Return must equal [receivedQty].
Future<SpareDispositionResult?> showSpareDispositionDialog({
  required BuildContext context,
  required int receivedQty,
  String partLabel = 'Spare',
  int initialUsed = -1,
  int initialHold = 0,
  int initialReturn = 0,
}) {
  return showDialog<SpareDispositionResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _SpareDispositionDialog(
      receivedQty: receivedQty < 1 ? 1 : receivedQty,
      partLabel: partLabel,
      initialUsed: initialUsed,
      initialHold: initialHold,
      initialReturn: initialReturn,
    ),
  );
}

class _SpareDispositionDialog extends StatefulWidget {
  final int receivedQty;
  final String partLabel;
  final int initialUsed;
  final int initialHold;
  final int initialReturn;

  const _SpareDispositionDialog({
    required this.receivedQty,
    required this.partLabel,
    required this.initialUsed,
    required this.initialHold,
    required this.initialReturn,
  });

  @override
  State<_SpareDispositionDialog> createState() =>
      _SpareDispositionDialogState();
}

class _SpareDispositionDialogState extends State<_SpareDispositionDialog> {
  late final TextEditingController _usedCtrl;
  late final TextEditingController _holdCtrl;
  late final TextEditingController _retCtrl;
  late final TextEditingController _serialOutCtrl;
  late final TextEditingController _remarkCtrl;
  String? _error;

  int get _qty => widget.receivedQty;

  int _parse(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    var used = widget.initialUsed < 0 ? _qty : widget.initialUsed;
    var hold = widget.initialHold;
    var ret = widget.initialReturn;
    if (used + hold + ret != _qty) {
      used = _qty;
      hold = 0;
      ret = 0;
    }
    _usedCtrl = TextEditingController(text: '$used');
    _holdCtrl = TextEditingController(text: '$hold');
    _retCtrl = TextEditingController(text: '$ret');
    _serialOutCtrl = TextEditingController();
    _remarkCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _usedCtrl.dispose();
    _holdCtrl.dispose();
    _retCtrl.dispose();
    _serialOutCtrl.dispose();
    _remarkCtrl.dispose();
    super.dispose();
  }

  void _sync() {
    final u = _parse(_usedCtrl).clamp(0, 999999);
    final h = _parse(_holdCtrl).clamp(0, 999999);
    final r = _parse(_retCtrl).clamp(0, 999999);
    setState(() {
      _error = (u + h + r == _qty)
          ? null
          : 'Must add up to $_qty (now ${u + h + r})';
    });
  }

  void _fill({required int u, required int h, required int r}) {
    _usedCtrl.text = '$u';
    _holdCtrl.text = '$h';
    _retCtrl.text = '$r';
    _sync();
  }

  Widget _qtyField(String label, TextEditingController c) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.hwSlate,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: c,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => _sync(),
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        'Record spare usage',
        style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${widget.partLabel}\nReceived qty: $_qty',
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppColors.hwSlate900),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _qtyField('Used', _usedCtrl),
                const SizedBox(width: 8),
                _qtyField('Hold', _holdCtrl),
                const SizedBox(width: 8),
                _qtyField('Return', _retCtrl),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _serialOutCtrl,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Defective serial (old)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _remarkCtrl,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                isDense: true,
                labelText: 'Remarks',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => _fill(u: _qty, h: 0, r: 0),
                  child: const Text('Use all'),
                ),
                TextButton(
                  onPressed: () => _fill(u: 0, h: _qty, r: 0),
                  child: const Text('Hold all'),
                ),
                TextButton(
                  onPressed: () => _fill(u: 0, h: 0, r: _qty),
                  child: const Text('Return all'),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(
                _error!,
                style: GoogleFonts.inter(
                    fontSize: 12, color: Colors.red.shade700),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _error != null
              ? null
              : () => Navigator.of(context).pop(
                    SpareDispositionResult(
                      usedQty: _parse(_usedCtrl),
                      holdQty: _parse(_holdCtrl),
                      returnQty: _parse(_retCtrl),
                      serialIn: '',
                      serialOut: _serialOutCtrl.text.trim(),
                      remark: _remarkCtrl.text.trim(),
                    ),
                  ),
          child: Text('Save', style: TextStyle(color: AppColors.primary)),
        ),
      ],
    );
  }
}
