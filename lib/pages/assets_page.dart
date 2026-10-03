import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';
import '../widgets/glass_charts.dart';

class AssetsPage extends StatelessWidget {
  final MoneykuStateData data;
  final String mode;
  final VoidCallback onBack;
  final VoidCallback onToggleHideBalance;
  final VoidCallback onRefresh;

  const AssetsPage({
    super.key,
    required this.data,
    required this.mode,
    required this.onBack,
    required this.onToggleHideBalance,
    required this.onRefresh,
  });

  Future<void> _openAddDialog(BuildContext context, MoneykuPalette palette) async {
    String kind = 'asset';
    final nameCtrl = TextEditingController();
    final symCtrl = TextEditingController(text: 'BBCA');
    final valCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    String? err;

    await showMoneykuSheet<void>(
      context: context,
      palette: palette,
      title: 'Tambah Aset / Investasi',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MoneykuSegmentedPill(
              items: const [('asset', 'Aset Tetap'), ('invest', 'Investasi')],
              value: kind,
              onChanged: (v) => setS(() {
                err = null;
                kind = v;
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: kind == 'asset' ? 'Nama Aset (mis. Emas Antam, Motor)' : 'Nama Investasi',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            if (kind == 'invest') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: symCtrl,
                      style: TextStyle(color: palette.sheetFg),
                      decoration: InputDecoration(
                        labelText: 'Simbol (BBCA/BTC)',
                        filled: true,
                        fillColor: palette.sheetCard,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: palette.sheetFg),
                      decoration: InputDecoration(
                        labelText: 'Jumlah Unit',
                        filled: true,
                        fillColor: palette.sheetCard,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: valCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) {
                if (err != null) setS(() => err = null);
              },
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: kind == 'asset' ? 'Nilai Sekarang (Rp)' : 'Harga Per Unit (Rp)',
                errorText: err,
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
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
              onPressed: () {
                final cleanName = nameCtrl.text.trim();
                final rawVal = valCtrl.text.trim();
                final v = rawVal.startsWith('-')
                    ? 0
                    : (int.tryParse(rawVal.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0);
                final q = double.tryParse(qtyCtrl.text.replaceAll(',', '.')) ?? 0;
                if (cleanName.isEmpty) {
                  setS(() => err = 'Nama wajib diisi');
                  return;
                }
                if (v <= 0 || (kind == 'invest' && q <= 0)) {
                  setS(() => err = 'Nominal dan jumlah unit harus lebih dari Rp 0');
                  return;
                }
                if (kind == 'asset') {
                  RustBridge.instance.call('create_asset', {
                    'name': cleanName,
                    'category': 'gold',
                    'purchase_price': v,
                    'current_value': v,
                    'mode': mode,
                  });
                } else {
                  RustBridge.instance.call('create_investment', {
                    'name': cleanName,
                    'symbol': symCtrl.text.trim().toUpperCase(),
                    'asset_type': 'stock',
                    'quantity': q,
                    'avg_buy_price': v,
                    'current_price': v,
                    'mode': mode,
                  });
                }
                onRefresh();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(data.settings);
    final hidden = data.settings['balance_hidden'] == true;
    final rep = data.report;
    final invs = data.investments.where((i) => i['mode'] == mode).toList();
    final fas = data.fixedAssets.where((f) => f['mode'] == mode).toList();
    final walletsCount = data.wallets.where((w) => w.mode == mode && !w.excludeFromBalance).length;

    final liqPos = rep.liquidAssets.clamp(0, 1 << 60);
    final invPos = rep.investmentAssets.clamp(0, 1 << 60);
    final fixPos = rep.fixedAssetsValue.clamp(0, 1 << 60);
    final gross = liqPos + invPos + fixPos;
    final liqPct = gross > 0 ? ((liqPos / gross) * 100).round() : 0;
    final invPct = gross > 0 ? ((invPos / gross) * 100).round() : 0;
    final fixPct = gross > 0 ? ((fixPos / gross) * 100).round() : 0;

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
                  MoneykuCircleBtn(icon: Icons.arrow_back_rounded, bg: palette.heroSurface, fg: palette.heroFg, onTap: onBack),
                  Expanded(
                    child: Text('Aset',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  MoneykuCircleBtn(
                    icon: hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: onToggleHideBalance,
                  ),
                  const SizedBox(width: 8),
                  MoneykuCircleBtn(
                    icon: Icons.add_rounded,
                    bg: palette.heroSurface,
                    fg: palette.heroFg,
                    onTap: () => _openAddDialog(context, palette),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Kekayaan bersih', style: TextStyle(fontSize: 13.5, color: palette.heroMute)),
                  const SizedBox(height: 4),
                  Text(fmtRp(rep.netWorth, hidden: hidden),
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  const SizedBox(height: 12),
                  SparklineChart(
                    color: palette.accent,
                    height: 54,
                    points: [
                      rep.netWorth * 0.78,
                      rep.netWorth * 0.85,
                      rep.netWorth * 0.92,
                      rep.netWorth.toDouble(),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Komposisi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                      Text(DateTime.now().toIso8601String().substring(0, 10),
                          style: TextStyle(fontSize: 12.5, color: palette.sheetMute)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _compRow(palette, Icons.water_drop_rounded, const Color(0xFF0EA5E9), 'Likuid',
                      '$liqPct% · $walletsCount dompet di total saldo', fmtRp(rep.liquidAssets, hidden: hidden)),
                  _compRow(palette, Icons.show_chart_rounded, palette.posColor, 'Investasi',
                      '$invPct% · ${invs.length} instrumen aktif', fmtRp(rep.investmentAssets, hidden: hidden)),
                  _compRow(palette, Icons.home_work_rounded, GlassTokens.amber, 'Aset tetap',
                      '$fixPct% · ${fas.length} aset tercatat', fmtRp(rep.fixedAssetsValue, hidden: hidden)),
                  _compRow(palette, Icons.credit_card_rounded, palette.negColor, 'Utang',
                      'Utang, kartu kredit, cicilan', fmtRp(rep.liabilities, hidden: hidden)),
                  const SizedBox(height: 14),
                  if (invs.isNotEmpty) ...[
                    Text('Portofolio Investasi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
                    const SizedBox(height: 8),
                    for (final i in invs)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${i['name']} (${i['symbol']})',
                                      style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                                  Text('${i['quantity']} unit', style: TextStyle(fontSize: 12, color: palette.sheetMute)),
                                ],
                              ),
                            ),
                            Text(
                              fmtRp(((i['quantity'] as num).toDouble() * (i['current_price'] as num).toDouble()).round(), hidden: hidden),
                              style: TextStyle(fontWeight: FontWeight.w800, color: palette.posColor),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (fas.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Aset Tetap', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
                    const SizedBox(height: 8),
                    for (final a in fas)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(a['name'].toString(), style: TextStyle(fontWeight: FontWeight.w700, color: palette.sheetFg)),
                            Text(fmtRp((a['current_value'] as num).toInt(), hidden: hidden),
                                style: TextStyle(fontWeight: FontWeight.w800, color: palette.sheetFg)),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _compRow(MoneykuPalette palette, IconData icon, Color color, String title, String sub, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
                Text(sub, style: TextStyle(fontSize: 12, color: palette.sheetMute)),
              ],
            ),
          ),
          Text(val, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: palette.sheetFg)),
        ],
      ),
    );
  }
}
