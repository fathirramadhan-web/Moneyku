import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class TransactionRowTile extends StatelessWidget {
  final TransactionItem tx;
  final MoneykuStateData data;
  final MoneykuPalette palette;
  final bool hidden;
  final bool selectable;
  final bool selected;
  final VoidCallback? onTap;

  const TransactionRowTile({
    super.key,
    required this.tx,
    required this.data,
    required this.palette,
    required this.hidden,
    this.selectable = false,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cat = data.categories.where((c) => c.id == tx.categoryId).firstOrNull;
    final wallet = data.wallets.where((w) => w.id == tx.walletId).firstOrNull;
    final amtColor = tx.txType == 'income'
        ? palette.posColor
        : tx.txType == 'expense'
            ? palette.negColor
            : palette.sheetFg;
    final iconBg = tx.txType == 'income'
        ? palette.posColor.withValues(alpha: 0.12)
        : tx.txType == 'expense'
            ? parseHexColor(cat?.color ?? '#10B981').withValues(alpha: 0.15)
            : GlassTokens.cyan.withValues(alpha: 0.14);
    final iconFg = tx.txType == 'income'
        ? palette.posColor
        : tx.txType == 'expense'
            ? parseHexColor(cat?.color ?? '#10B981')
            : GlassTokens.cyan;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? palette.accent.withValues(alpha: 0.14) : palette.sheetCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? palette.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            if (selectable) ...[
              Icon(
                selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                color: selected ? palette.accent : palette.sheetMute,
                size: 20,
              ),
              const SizedBox(width: 10),
            ],
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                tx.txType == 'transfer'
                    ? Icons.swap_horiz_rounded
                    : categoryVectorIcon(cat?.id, cat?.name ?? tx.description),
                color: iconFg,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: palette.sheetFg,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${cat?.name ?? (tx.txType == 'transfer' ? 'Transfer' : 'Umum')} · ${wallet?.name ?? tx.walletId} · ${tx.date}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: palette.sheetMute),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  fmtSignedRp(tx.amount, tx.txType, hidden: hidden),
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: amtColor),
                ),
                if (tx.approvalStatus != 'approved')
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: (tx.approvalStatus == 'rejected' ? GlassTokens.neg : GlassTokens.amber)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tx.approvalStatus == 'rejected' ? 'Ditolak' : 'Pending',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: tx.approvalStatus == 'rejected' ? GlassTokens.neg : GlassTokens.amber,
                      ),
                    ),
                  ),
                if (tx.isPrive)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: GlassTokens.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text('Prive', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: GlassTokens.amber)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showTransactionDetailSheet({
  required BuildContext context,
  required TransactionItem tx,
  required MoneykuStateData data,
  required MoneykuPalette palette,
  required VoidCallback onRefresh,
}) async {
  final descCtrl = TextEditingController(text: tx.description);
  final amtCtrl = TextEditingController(text: tx.amount.toString());
  final notesCtrl = TextEditingController(text: tx.notes);
  String? catId = tx.categoryId;
  bool editing = false;
  String? err;

  await showMoneykuSheet<void>(
    context: context,
    palette: palette,
    title: 'Detail Transaksi',
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) {
        final cat = data.categories.where((c) => c.id == catId).firstOrNull;
        final wallet = data.wallets.where((w) => w.id == tx.walletId).firstOrNull;
        final toWallet = tx.toWalletId != null ? data.wallets.where((w) => w.id == tx.toWalletId).firstOrNull : null;
        final cats = data.categories.where((c) => c.txType == (tx.txType == 'income' ? 'income' : 'expense') && c.parentId == null).toList();

        if (!editing) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.txType == 'income' ? 'Pemasukan' : tx.txType == 'transfer' ? 'Transfer' : 'Pengeluaran',
                      style: TextStyle(fontSize: 12, color: palette.sheetMute, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      fmtSignedRp(tx.amount, tx.txType),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: tx.txType == 'income' ? palette.posColor : tx.txType == 'expense' ? palette.negColor : palette.sheetFg,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(tx.description, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: palette.sheetFg)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _detailRow(palette, 'Tanggal & Waktu', '${tx.date} · ${tx.time}'),
              _detailRow(palette, 'Dompet', toWallet != null ? '${wallet?.name ?? ''} → ${toWallet.name}' : (wallet?.name ?? tx.walletId)),
              if (tx.txType != 'transfer') _detailRow(palette, 'Kategori', cat?.name ?? 'Umum'),
              if (tx.notes.isNotEmpty) _detailRow(palette, 'Catatan', tx.notes),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setS(() => editing = true),
                      icon: const Icon(Icons.edit_rounded, size: 17),
                      label: const Text('Ubah'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: GlassTokens.neg, foregroundColor: Colors.white),
                      onPressed: () {
                        RustBridge.instance.call('delete_tx', {'id': tx.id});
                        onRefresh();
                        Navigator.pop(ctx);
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 17),
                      label: const Text('Hapus'),
                    ),
                  ),
                ],
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: descCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Deskripsi',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Nominal (Rp)',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            if (tx.txType != 'transfer') ...[
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: cats.any((c) => c.id == catId) ? catId : null,
                dropdownColor: palette.sheetBg,
                decoration: InputDecoration(
                  labelText: 'Kategori',
                  filled: true,
                  fillColor: palette.sheetCard,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
                items: cats.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name, style: TextStyle(color: palette.sheetFg)))).toList(),
                onChanged: (v) => setS(() => catId = v),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              style: TextStyle(color: palette.sheetFg),
              decoration: InputDecoration(
                labelText: 'Catatan',
                filled: true,
                fillColor: palette.sheetCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            if (err != null) ...[
              const SizedBox(height: 10),
              Text(err!, style: const TextStyle(color: GlassTokens.neg, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setS(() {
                      err = null;
                      editing = false;
                    }),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: palette.accent, foregroundColor: palette.accentOnColor),
                    onPressed: () {
                      final desc = descCtrl.text.trim();
                      final rawAmt = amtCtrl.text.trim();
                      final amtDigits = rawAmt.replaceAll(RegExp(r'[^0-9]'), '');
                      final parsedAmt = (rawAmt.isEmpty || rawAmt.startsWith('-'))
                          ? 0
                          : (int.tryParse(amtDigits) ?? 0);
                      if (desc.isEmpty) {
                        setS(() => err = 'Deskripsi tidak boleh kosong');
                        return;
                      }
                      if (parsedAmt <= 0) {
                        setS(() => err = 'Nominal harus lebih dari Rp 0');
                        return;
                      }
                      RustBridge.instance.call('update_tx', {
                        'id': tx.id,
                        'description': desc,
                        'amount': parsedAmt,
                        'category_id': catId,
                        'notes': notesCtrl.text,
                      });
                      onRefresh();
                      Navigator.pop(ctx);
                    },
                    child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

Widget _detailRow(MoneykuPalette palette, String k, String v) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: TextStyle(fontSize: 13, color: palette.sheetMute)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            v,
            textAlign: TextAlign.right,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: palette.sheetFg),
          ),
        ),
      ],
    ),
  );
}
