import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class CatatSheet extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final String initialType;
  final String initialDate;
  final bool initialPrive;
  final String? initialWalletId;
  final VoidCallback onSaved;

  const CatatSheet({
    super.key,
    required this.data,
    required this.mode,
    this.initialType = 'expense',
    required this.initialDate,
    this.initialPrive = false,
    this.initialWalletId,
    required this.onSaved,
  });

  @override
  State<CatatSheet> createState() => _CatatSheetState();
}

class _CatatSheetState extends State<CatatSheet> {
  late String _txType;
  late String _date;
  late bool _isPrive;
  String? _categoryId;
  String? _walletId;
  String? _toWalletId;
  String _expr = '0';
  bool _mathMode = false;
  int _adminFee = 0;
  String? _inlineError;

  final _descCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _txType = widget.initialType;
    _date = widget.initialDate;
    _isPrive = widget.initialPrive;
    final wallets = widget.data.wallets.where((w) => w.mode == widget.mode).toList();
    if (_txType == 'transfer' && wallets.length < 2) {
      _txType = 'expense';
    }
    if (widget.initialWalletId != null && wallets.any((w) => w.id == widget.initialWalletId)) {
      _walletId = widget.initialWalletId;
    } else if (wallets.isNotEmpty) {
      _walletId = wallets.first.id;
    }
    if (wallets.length > 1) {
      _toWalletId = wallets.firstWhere((w) => w.id != _walletId, orElse: () => wallets[1]).id;
    } else if (wallets.isNotEmpty) {
      _toWalletId = wallets.first.id;
    }
    _syncDefaultCategory();
  }

  void _syncDefaultCategory() {
    final targetType = _txType == 'income' ? 'income' : 'expense';
    final cats = widget.data.categories.where((c) => c.txType == targetType && c.parentId == null).toList();
    if (cats.isNotEmpty && !cats.any((c) => c.id == _categoryId)) {
      _categoryId = cats.first.id;
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  int? _evalExprOrNull() {
    final clean = _expr.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-');
    final hasOp = _expr.contains(RegExp(r'[+\-×÷]'));
    final res = RustBridge.instance.call('eval_math', {'expr': clean});
    if (res['ok'] == true) {
      return (res['value'] as num).toInt();
    }
    if (hasOp) return null;
    return int.tryParse(clean.replaceAll(RegExp(r'[^0-9]'), ''));
  }

  String _formattedDisplay() {
    final hasOp = _expr.contains(RegExp(r'[+\-×÷]'));
    if (hasOp) return _expr;
    final v = int.tryParse(_expr) ?? 0;
    return fmtRp(v);
  }

  void _tapKey(String key) {
    setState(() {
      _inlineError = null;
      if (key == 'BS') {
        if (_expr.length <= 1) {
          _expr = '0';
        } else {
          _expr = _expr.substring(0, _expr.length - 1);
        }
        return;
      }
      if (key == 'C') {
        _expr = '0';
        return;
      }
      if (key == '000') {
        if (_expr != '0') {
          _expr += '000';
        }
        return;
      }
      if (['+', '-', '×', '÷'].contains(key)) {
        if (_expr.isNotEmpty && !['+', '-', '×', '÷'].contains(_expr[_expr.length - 1])) {
          _expr += key;
        }
        return;
      }
      if (_expr == '0') {
        _expr = key == ',' ? '0' : key;
      } else if (key != ',') {
        _expr += key;
      }
    });
  }

  Future<void> _pasteClipboard() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = clip?.text ?? '';
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isNotEmpty) {
      setState(() {
        _inlineError = null;
        _expr = digits;
      });
    } else if (mounted) {
      setState(() => _inlineError = 'Tidak ada angka di papan klip');
    }
  }

  Future<void> _openVoiceOrTextDialog(MoneykuPalette palette) async {
    final ctrl = TextEditingController();
    final ok = await showMoneykuSheet<bool>(
      context: context,
      palette: palette,
      title: 'Dikte / Input Cepat',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const MokuMascotImage(aiMode: true, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tulis atau diktekan transaksi seperti "Kopi susu 25rb" atau beberapa transaksi sekaligus.',
                  style: TextStyle(fontSize: 13, color: palette.sheetMute),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: ctrl,
            maxLines: 3,
            style: TextStyle(color: palette.sheetFg),
            decoration: InputDecoration(
              hintText: 'Contoh: Bakmi GM 65rb, Gojek 18rb, Kopi Kenangan 24rb',
              filled: true,
              fillColor: palette.sheetCard,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.accent,
              foregroundColor: palette.accentOnColor,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Proses & Catat', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      if (_walletId == null) {
        if (mounted) {
          setState(() => _inlineError = 'Buat dompet terlebih dahulu di menu Dompet');
        }
        return;
      }
      final res = RustBridge.instance.call('batch_create_tx', {
        'text': ctrl.text.trim(),
        'wallet_id': _walletId,
        'mode': widget.mode,
        'date': _date,
      });
      final count = (res['count'] as num?)?.toInt() ?? 0;
      if (count <= 0) {
        if (mounted) {
          setState(() => _inlineError = 'Tidak ditemukan nominal transaksi dari kalimat tersebut');
        }
        return;
      }
      widget.onSaved();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$count transaksi berhasil dicatat!')),
        );
      }
    }
  }

  Future<void> _openOcrSheet(MoneykuPalette palette) async {
    final ctrl = TextEditingController();
    final ok = await showMoneykuSheet<bool>(
      context: context,
      palette: palette,
      title: 'Pindai Struk (OCR)',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tempel teks struk belanja atau isi contoh struk untuk diekstrak otomatis oleh engine Rust.',
              style: TextStyle(fontSize: 13, color: palette.sheetMute),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: ActionChip(
                label: const Text('Isi Contoh Struk'),
                onPressed: () {
                  const sample = 'KOPI SENJA\nEs Kopi Susu x2 50.000\nCroissant 36.350\nTOTAL 86.350';
                  setS(() {
                    ctrl.value = const TextEditingValue(
                      text: sample,
                      selection: TextSelection.collapsed(offset: sample.length),
                    );
                  });
                },
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 5,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                hintText: 'KOPI SENJA\nEs Kopi Susu 50.000\nTOTAL 86.350',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ekstrak Struk', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      final parsed = RustBridge.instance.call('moku_ocr', {'raw_text': ctrl.text});
      setState(() {
        _txType = 'expense';
        _expr = (parsed['amount'] ?? 0).toString();
        _descCtrl.text = (parsed['merchant'] ?? '').toString();
        _categoryId = parsed['suggested_category_id']?.toString();
      });
    }
  }

  Future<void> _openExtraDetails(MoneykuPalette palette, List<WalletItem> wallets) async {
    final adminCtrl = TextEditingController(text: _adminFee > 0 ? _adminFee.toString() : '');
    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Detail Tambahan',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Dompet Sumber', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: wallets.map((w) {
                final sel = w.id == _walletId;
                return ChoiceChip(
                  label: Text(w.name),
                  selected: sel,
                  onSelected: (_) {
                    setS(() => _walletId = w.id);
                    setState(() => _walletId = w.id);
                  },
                );
              }).toList(),
            ),
            if (_txType == 'transfer') ...[
              const SizedBox(height: 14),
              Text('Dompet Tujuan', style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: wallets.map((w) {
                  final sel = w.id == _toWalletId;
                  return ChoiceChip(
                    label: Text(w.name),
                    selected: sel,
                    onSelected: (_) {
                      setS(() => _toWalletId = w.id);
                      setState(() => _toWalletId = w.id);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: adminCtrl,
                keyboardType: TextInputType.number,
                style: TextStyle(color: palette.sheetFg),
                decoration: InputDecoration(
                  labelText: 'Biaya Admin Transfer (Rp)',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
                onChanged: (v) => _adminFee = int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.tryParse(_date) ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null) {
                        final ds = picked.toIso8601String().substring(0, 10);
                        setS(() => _date = ds);
                        setState(() => _date = ds);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(_date),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Catatan tambahan',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            if (widget.mode == 'business') ...[
              const SizedBox(height: 8),
              SwitchListTile(
                value: _isPrive,
                onChanged: (v) {
                  setS(() => _isPrive = v);
                  setState(() => _isPrive = v);
                },
                title: Text('Tandai sebagai Prive Pemilik', style: TextStyle(color: palette.sheetFg)),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: palette.accent,
                foregroundColor: palette.accentOnColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Terapkan', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final evaluated = _evalExprOrNull();
    if (evaluated == null) {
      setState(() => _inlineError = 'Ekspresi kalkulator tidak valid (mis. pembagian nol)');
      return;
    }
    final amount = evaluated;
    if (amount <= 0) {
      setState(() => _inlineError = 'Nominal harus lebih dari 0');
      return;
    }
    if (_walletId == null) {
      setState(() => _inlineError = 'Buat dompet terlebih dahulu di menu Dompet');
      return;
    }
    if (_txType == 'transfer' && _walletId == _toWalletId) {
      setState(() => _inlineError = 'Dompet asal dan tujuan harus berbeda');
      return;
    }
    if (_inlineError != null) {
      setState(() => _inlineError = null);
    }

    if (_txType == 'expense' || _txType == 'transfer') {
      final src = widget.data.wallets.where((w) => w.id == _walletId).firstOrNull;
      final deduction = amount + (_txType == 'transfer' ? _adminFee : 0);
      if (src != null && src.kind != 'credit_card' && deduction > src.balance) {
        final palette = MoneykuPalette.fromSettings(widget.data.settings);
        final proceed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: palette.sheetBg,
            title: Text(
              'Saldo Dompet Tidak Cukup',
              style: TextStyle(color: palette.sheetFg, fontWeight: FontWeight.w800),
            ),
            content: Text(
              'Nominal ${fmtRp(deduction)} melebihi saldo ${src.name} (${fmtRp(src.balance)}). Tetap lanjutkan?',
              style: TextStyle(color: palette.sheetMute),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('Batal', style: TextStyle(color: palette.sheetMute)),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text(
                  'Tetap Catat',
                  style: TextStyle(color: GlassTokens.neg, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        );
        if (proceed != true || !mounted) return;
      }
    }

    RustBridge.instance.call('create_tx', {
      'tx_type': _txType,
      'amount': amount,
      'date': _date,
      'description': _descCtrl.text.trim().isEmpty
          ? (_txType == 'transfer' ? 'Transfer Antar Dompet' : 'Transaksi')
          : _descCtrl.text.trim(),
      'category_id': _txType == 'transfer' ? null : _categoryId,
      'wallet_id': _walletId,
      'to_wallet_id': _txType == 'transfer' ? _toWalletId : null,
      'admin_fee': _txType == 'transfer' ? _adminFee : 0,
      'notes': _notesCtrl.text,
      'mode': widget.mode,
      'is_prive': _isPrive,
    });

    widget.onSaved();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(widget.data.settings);
    final wallets = widget.data.wallets.where((w) => w.mode == widget.mode).toList();
    final catType = _txType == 'income' ? 'income' : 'expense';
    final cats = widget.data.categories.where((c) => c.txType == catType && c.parentId == null).toList();
    final activeWallet = wallets.where((w) => w.id == _walletId).firstOrNull ?? wallets.firstOrNull;
    final destWallet = wallets.where((w) => w.id == _toWalletId).firstOrNull ?? wallets.firstOrNull;
    final evalNullable = _evalExprOrNull();
    final evalPreview = evalNullable ?? 0;
    final hasExpr = _expr.contains(RegExp(r'[+\-×÷]'));

    return Container(
      height: MediaQuery.of(context).size.height * 0.94,
      decoration: BoxDecoration(
        color: palette.heroBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: MoneykuHeroBackdrop(
        palette: palette,
        child: Column(
          children: [
            // Top bar: X, Title, Mic, Camera
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Row(
                children: [
                  MoneykuCircleBtn(
                    icon: Icons.close_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      'Catat transaksi',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: palette.heroFg),
                    ),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.mic_none_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openVoiceOrTextDialog(palette),
                  ),
                  const SizedBox(width: 8),
                  MoneykuCircleBtn(
                    icon: Icons.photo_camera_outlined,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openOcrSheet(palette),
                  ),
                ],
              ),
            ),

            // Segmented Keluar | Masuk | Transfer + ...
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: MoneykuSegmentedPill(
                      darkSurface: palette.heroIsDark,
                      items: [
                        ('expense', 'Keluar'),
                        ('income', 'Masuk'),
                        if (wallets.length >= 2) ('transfer', 'Transfer'),
                      ],
                      value: _txType,
                      onChanged: (v) => setState(() {
                        _inlineError = null;
                        _txType = v;
                        _syncDefaultCategory();
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    color: palette.sheetBg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    onSelected: (v) {
                      if (v == 'batch') {
                        _openVoiceOrTextDialog(palette);
                      } else if (v == 'details') {
                        _openExtraDetails(palette, wallets);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'batch',
                        child: Row(
                          children: [
                            Icon(Icons.notes_rounded, size: 18, color: palette.sheetFg),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text('Banyak transaksi? Tulis satu kalimat',
                                  maxLines: 2,
                                  style: TextStyle(color: palette.sheetFg, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'details',
                        child: Row(
                          children: [
                            Icon(Icons.tune_rounded, size: 18, color: palette.sheetFg),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text('Dompet, tanggal & catatan',
                                  maxLines: 2,
                                  style: TextStyle(color: palette.sheetFg, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                    ],
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.heroSurface,
                      ),
                      child: Icon(Icons.more_horiz_rounded, color: palette.heroFg),
                    ),
                  ),
                ],
              ),
            ),

            // Middle Display Area (Amount + Description + Category/Wallet chips)
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Jumlah', style: TextStyle(fontSize: 13, color: palette.heroMute)),
                        const SizedBox(width: 10),
                        InkWell(
                          onTap: _pasteClipboard,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: palette.heroSurface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.content_paste_rounded, size: 13, color: palette.heroMute),
                                const SizedBox(width: 5),
                                Text('Tempel', style: TextStyle(fontSize: 12, color: palette.heroMute, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formattedDisplay(),
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w800,
                                color: evalPreview > 0 ? palette.heroFg : palette.heroMute,
                                letterSpacing: -1,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 3,
                          height: 36,
                          margin: const EdgeInsets.only(left: 4),
                          decoration: BoxDecoration(
                            color: palette.accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                    if (hasExpr) ...[
                      const SizedBox(height: 4),
                      Text(
                        evalNullable != null ? '= ${fmtRp(evalPreview)}' : 'Ekspresi tidak valid',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: evalNullable != null ? palette.accent : GlassTokens.neg,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Deskripsi transaksi (opsional)',
                        style: TextStyle(fontSize: 12.5, color: palette.heroMute),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _descCtrl,
                      style: TextStyle(color: palette.heroFg, fontSize: 14),
                      decoration: InputDecoration(
                        prefixIcon: Icon(Icons.edit_note_rounded, color: palette.heroMute),
                        hintText: _txType == 'transfer' ? 'Transfer saldo' : 'Mis. Kopi Susu',
                        hintStyle: TextStyle(color: palette.heroMute.withValues(alpha: 0.6)),
                        filled: true,
                        fillColor: palette.heroSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Category chips or Transfer wallet selectors
                    if (_txType != 'transfer')
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: cats.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final c = cats[i];
                            final sel = c.id == _categoryId;
                            return MoneykuHeroChip(
                              label: c.name,
                              icon: categoryVectorIcon(c.id, c.name),
                              selected: sel,
                              palette: palette,
                              onTap: () => setState(() => _categoryId = c.id),
                            );
                          },
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _openExtraDetails(palette, wallets),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: palette.heroSurface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  'Dari: ${activeWallet?.name ?? "-"}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: palette.heroFg, fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(Icons.arrow_forward_rounded, color: palette.accent, size: 18),
                          ),
                          Expanded(
                            child: InkWell(
                              onTap: () => _openExtraDetails(palette, wallets),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: palette.heroSurface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  'Ke: ${destWallet?.name ?? "-"}',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: palette.heroFg, fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                    const SizedBox(height: 10),
                    // Compact Wallet & Date pill bar
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InkWell(
                          onTap: () => _openExtraDetails(palette, wallets),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: palette.heroSurface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(walletKindIcon(activeWallet?.kind ?? 'bank'), size: 14, color: palette.accent),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    activeWallet?.name ?? 'Dompet',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: palette.heroFg, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => _openExtraDetails(palette, wallets),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: palette.heroSurface,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.calendar_today_rounded, size: 13, color: palette.heroMute),
                                const SizedBox(width: 6),
                                Text(
                                  _date,
                                  style: TextStyle(fontSize: 12, color: palette.heroFg, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Elevated White/Light Calculator Keypad (exact SAVVR numpad layout!)
            Container(
              decoration: BoxDecoration(
                color: palette.sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_inlineError != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: GlassTokens.neg.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: GlassTokens.neg.withValues(alpha: 0.45)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 16, color: GlassTokens.neg),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _inlineError!,
                              style: const TextStyle(color: GlassTokens.neg, fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_mathMode)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          for (final op in ['+', '-', '×', '÷', 'C'])
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 3),
                                child: _NumpadKey(
                                  label: op,
                                  bg: op == 'C' ? GlassTokens.neg.withValues(alpha: 0.12) : palette.sheetCard,
                                  fg: op == 'C' ? GlassTokens.neg : palette.sheetFg,
                                  height: 42,
                                  onTap: () => _tapKey(op),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(child: _NumpadKey(label: '1', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('1'))),
                      const SizedBox(width: 8),
                      Expanded(child: _NumpadKey(label: '2', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('2'))),
                      const SizedBox(width: 8),
                      Expanded(child: _NumpadKey(label: '3', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('3'))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _NumpadKey(
                          icon: Icons.backspace_outlined,
                          bg: palette.sheetCard,
                          fg: palette.sheetFg,
                          onTap: () => _tapKey('BS'),
                          onLongPress: () => _tapKey('C'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _NumpadKey(label: '4', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('4'))),
                      const SizedBox(width: 8),
                      Expanded(child: _NumpadKey(label: '5', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('5'))),
                      const SizedBox(width: 8),
                      Expanded(child: _NumpadKey(label: '6', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('6'))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _NumpadKey(
                          label: '÷ ×',
                          bg: _mathMode ? palette.accent.withValues(alpha: 0.22) : palette.sheetCard,
                          fg: palette.sheetFg,
                          onTap: () => setState(() => _mathMode = !_mathMode),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: _NumpadKey(label: '7', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('7'))),
                                const SizedBox(width: 8),
                                Expanded(child: _NumpadKey(label: '8', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('8'))),
                                const SizedBox(width: 8),
                                Expanded(child: _NumpadKey(label: '9', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('9'))),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(child: _NumpadKey(label: ',', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey(','))),
                                const SizedBox(width: 8),
                                Expanded(child: _NumpadKey(label: '0', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('0'))),
                                const SizedBox(width: 8),
                                Expanded(child: _NumpadKey(label: '000', bg: palette.sheetCard, fg: palette.sheetFg, onTap: () => _tapKey('000'))),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 1,
                        child: Material(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            onTap: _submit,
                            borderRadius: BorderRadius.circular(18),
                            child: SizedBox(
                              height: 104,
                              child: Center(
                                child: Text(
                                  'Simpan',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: palette.accentOnColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumpadKey extends StatelessWidget {
  final String? label;
  final IconData? icon;
  final Color bg;
  final Color fg;
  final double height;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _NumpadKey({
    this.label,
    this.icon,
    required this.bg,
    required this.fg,
    this.height = 48,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: height,
          child: Center(
            child: icon != null
                ? Icon(icon, color: fg, size: 22)
                : Text(
                    label ?? '',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: fg),
                  ),
          ),
        ),
      ),
    );
  }
}
