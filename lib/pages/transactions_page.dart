import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/tx_widgets.dart';

class TransactionsPage extends StatefulWidget {
  final MoneykuStateData data;
  final String mode;
  final String ym;
  final ValueChanged<int> onShiftYm;
  final VoidCallback onBack;
  final VoidCallback onOpenCatat;
  final VoidCallback onRefresh;

  const TransactionsPage({
    super.key,
    required this.data,
    required this.mode,
    required this.ym,
    required this.onShiftYm,
    required this.onBack,
    required this.onOpenCatat,
    required this.onRefresh,
  });

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  String _filter = 'all';
  String _search = '';
  bool _selectMode = false;
  final Set<String> _selectedIds = {};

  @override
  void didUpdateWidget(covariant TransactionsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _filter = 'all';
      _search = '';
      _selectMode = false;
      _selectedIds.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(widget.data.settings);
    final hidden = widget.data.settings['balance_hidden'] == true;
    final list = widget.data.transactions
        .where((t) => t.mode == widget.mode && t.date.startsWith(widget.ym))
        .where((t) => _filter == 'all' || t.txType == _filter)
        .where((t) =>
            _search.isEmpty ||
            '${t.description} ${t.notes}'.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    final totalIn = list
        .where((t) => t.approvalStatus == 'approved' && t.txType == 'income')
        .fold<int>(0, (a, t) => a + t.amount);
    final totalOut = list
        .where((t) => t.approvalStatus == 'approved' && t.txType == 'expense')
        .fold<int>(0, (a, t) => a + t.amount);

    return MoneykuHeroBackdrop(
      palette: palette,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  MoneykuCircleBtn(icon: Icons.arrow_back_rounded, bg: palette.heroSurface, fg: palette.heroFg, onTap: widget.onBack),
                  Expanded(
                    child: Text('Transaksi',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: Icons.download_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final res = RustBridge.instance.call('export_csv');
                      await Clipboard.setData(ClipboardData(text: res['csv']?.toString() ?? ''));
                      if (mounted) {
                        messenger.showSnackBar(
                          const SnackBar(content: Text('CSV disalin ke papan klip')),
                        );
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.accent,
                    fg: palette.accentOnColor,
                    onTap: widget.onOpenCatat,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  MoneykuCircleBtn(
                    icon: Icons.chevron_left_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    size: 36,
                    onTap: () => widget.onShiftYm(-1),
                  ),
                  Text(ymLabel(widget.ym), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: palette.heroFg)),
                  MoneykuCircleBtn(
                    icon: Icons.chevron_right_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    size: 36,
                    onTap: () => widget.onShiftYm(1),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pemasukan', style: TextStyle(fontSize: 12, color: palette.heroMute)),
                        Text('+${fmtRp(totalIn, hidden: hidden)}',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.accent)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Pengeluaran', style: TextStyle(fontSize: 12, color: palette.heroMute)),
                        Text('-${fmtRp(totalOut, hidden: hidden)}',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          onChanged: (v) => setState(() => _search = v),
                          style: TextStyle(color: palette.sheetFg),
                          decoration: InputDecoration(
                            prefixIcon: Icon(Icons.search_rounded, color: palette.sheetMute),
                            hintText: 'Cari deskripsi atau catatan...',
                            filled: true,
                            fillColor: palette.sheetCard,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: () => setState(() {
                          _selectMode = !_selectMode;
                          _selectedIds.clear();
                        }),
                        child: Text(_selectMode ? 'Batal' : 'Pilih', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in [
                          ['all', 'Semua'],
                          ['expense', 'Keluar'],
                          ['income', 'Masuk'],
                          ['transfer', 'Transfer'],
                        ]) ...[
                          InkWell(
                            onTap: () => setState(() => _filter = f[0]),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                              decoration: BoxDecoration(
                                color: _filter == f[0] ? palette.sheetFg : palette.sheetCard,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                f[1],
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _filter == f[0] ? palette.sheetBg : palette.sheetMute,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  if (_selectMode && _selectedIds.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: GlassTokens.neg, foregroundColor: Colors.white),
                      onPressed: () {
                        RustBridge.instance.call('batch_delete_tx', {'ids': _selectedIds.toList()});
                        setState(() {
                          _selectedIds.clear();
                          _selectMode = false;
                        });
                        widget.onRefresh();
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: Text('Hapus ${_selectedIds.length} Transaksi'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (final tx in list)
                    TransactionRowTile(
                      tx: tx,
                      data: widget.data,
                      palette: palette,
                      hidden: hidden,
                      selectable: _selectMode,
                      selected: _selectedIds.contains(tx.id),
                      onTap: () {
                        if (_selectMode) {
                          setState(() {
                            if (_selectedIds.contains(tx.id)) {
                              _selectedIds.remove(tx.id);
                            } else {
                              _selectedIds.add(tx.id);
                            }
                          });
                        } else {
                          showTransactionDetailSheet(
                            context: context,
                            tx: tx,
                            data: widget.data,
                            palette: palette,
                            onRefresh: widget.onRefresh,
                          );
                        }
                      },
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
