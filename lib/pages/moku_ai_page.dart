import 'package:material_ui/material_ui.dart';
import '../bridge/rust_bridge.dart';
import '../models/moneyku_models.dart';
import '../theme/glass_theme.dart';

class MokuAiPage extends StatefulWidget {
  final MoneykuStateData data;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const MokuAiPage({
    super.key,
    required this.data,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  State<MokuAiPage> createState() => _MokuAiPageState();
}

class _MokuAiPageState extends State<MokuAiPage> {
  final _chatCtrl = TextEditingController();
  final _memCtrl = TextEditingController();

  @override
  void dispose() {
    _chatCtrl.dispose();
    _memCtrl.dispose();
    super.dispose();
  }

  Widget _buildFormattedText(String text, TextStyle baseStyle) {
    final spans = <InlineSpan>[];
    final pattern = RegExp(r'\*\*(.+?)\*\*');
    int lastEnd = 0;
    for (final match in pattern.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      );
      lastEnd = match.end;
    }
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }
    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
    );
  }

  void _sendPrompt(String text) {
    if (text.trim().isEmpty) return;
    RustBridge.instance.call('moku_chat', {'message': text.trim()});
    _chatCtrl.clear();
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final palette = MoneykuPalette.fromSettings(widget.data.settings);
    final rawName = widget.data.settings['full_name']?.toString().trim() ?? '';
    final name = rawName.isNotEmpty ? rawName.split(' ').first : 'Kamu';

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
                  MoneykuCircleBtn(icon: Icons.close_rounded, bg: palette.heroSurface, fg: palette.heroFg, onTap: widget.onBack),
                  Expanded(
                    child: Text('Moku AI',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.heroFg)),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  const MokuMascotImage(aiMode: true, size: 84),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hai $name, aku Moku AI.',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.heroFg)),
                        const SizedBox(height: 4),
                        Text(
                          'Asisten keuangan lokal berbasis Rust engine. Tanyakan kondisi kas, kategori terboros, atau batas harian.',
                          style: TextStyle(fontSize: 12.5, color: palette.heroMute, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  for (final q in [
                    'Bulan ini aku boros di mana?',
                    'Berapa batas aman belanja harian?',
                    'Berapa total kekayaan bersihku?',
                  ]) ...[
                    MoneykuHeroChip(
                      label: q,
                      icon: Icons.auto_awesome_rounded,
                      palette: palette,
                      onTap: () => _sendPrompt(q),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            MoneykuElevatedSheet(
              palette: palette,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Obrolan Keuangan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.sheetFg)),
                  const SizedBox(height: 12),
                  for (final m in widget.data.mokuMessages)
                    Align(
                      alignment: m['role'] == 'user' ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(13),
                        constraints: const BoxConstraints(maxWidth: 320),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: m['role'] == 'user' ? palette.accent : palette.sheetCard,
                        ),
                        child: _buildFormattedText(
                          m['content'].toString(),
                          TextStyle(
                            fontSize: 13.5,
                            color: m['role'] == 'user' ? palette.accentOnColor : palette.sheetFg,
                            fontWeight: m['role'] == 'user' ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chatCtrl,
                          style: TextStyle(color: palette.sheetFg),
                          decoration: InputDecoration(
                            hintText: 'Tanya soal keuanganmu...',
                            filled: true,
                            fillColor: palette.sheetCard,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onSubmitted: _sendPrompt,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: palette.accentOnColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        ),
                        onPressed: () => _sendPrompt(_chatCtrl.text),
                        child: const Text('Kirim', style: TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Divider(color: palette.sheetLine, height: 1),
                  const SizedBox(height: 16),
                  Text('Memori Moku', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: palette.sheetFg)),
                  const SizedBox(height: 8),
                  for (final mem in widget.data.mokuMemories)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: palette.sheetCard, borderRadius: BorderRadius.circular(14)),
                      child: Row(
                        children: [
                          Icon(Icons.psychology_alt_outlined, size: 18, color: palette.accent),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(mem['content'].toString(), style: TextStyle(fontSize: 13, color: palette.sheetFg)),
                          ),
                          IconButton(
                            tooltip: 'Hapus memori',
                            icon: Icon(Icons.close_rounded, size: 18, color: palette.sheetMute),
                            onPressed: () {
                              RustBridge.instance.call('delete_memory', {'id': mem['id']});
                              widget.onRefresh();
                            },
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _memCtrl,
                          style: TextStyle(color: palette.sheetFg),
                          decoration: InputDecoration(
                            hintText: 'Tambah memori baru...',
                            filled: true,
                            fillColor: palette.sheetCard,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        tooltip: 'Tambah memori',
                        style: IconButton.styleFrom(backgroundColor: palette.sheetFg, foregroundColor: palette.sheetBg),
                        onPressed: () {
                          if (_memCtrl.text.trim().isNotEmpty) {
                            RustBridge.instance.call('add_memory', {'content': _memCtrl.text.trim()});
                            _memCtrl.clear();
                            widget.onRefresh();
                          }
                        },
                        icon: const Icon(Icons.add_rounded),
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
