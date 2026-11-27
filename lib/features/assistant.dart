import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/i18n.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../data/assistant.dart';
import '../data/db.dart';

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});
  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  final _ctl = TextEditingController();
  final _scroll = ScrollController();
  int? _chat;
  List<Map<String, Object?>> _msgs = [];
  bool _busy = false;

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    if (db == null) return;
    if (_chat == null) {
      final c = await db.all('chats', order: 'created DESC', limit: 1);
      if (c.isNotEmpty) _chat = c.first['id'] as int;
    }
    if (_chat != null) _msgs = await db.all('msgs', where: 'chat_id=?', args: [_chat], order: 'id ASC');
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _send(String q) async {
    q = q.trim();
    if (q.isEmpty || _busy) return;
    final db = ref.read(dbProvider)!;
    final ar = context.isAr;
    setState(() => _busy = true);
    _ctl.clear();
    _chat ??= await db.insert('chats', {'title': q.length > 30 ? q.substring(0, 30) : q, 'created': DateTime.now().millisecondsSinceEpoch});
    await db.insert('msgs', {'chat_id': _chat, 'role': 'user', 'text': q, 'at': DateTime.now().millisecondsSinceEpoch});
    final r = await answer(q, ar, db);
    await db.insert('msgs', {'chat_id': _chat, 'role': r.urgent ? 'urgent' : 'bot', 'text': r.text, 'at': DateTime.now().millisecondsSinceEpoch});
    await _load();
    if (mounted) setState(() => _busy = false);
    await Future.delayed(const Duration(milliseconds: 100));
    if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  @override
  Widget build(BuildContext context) {
    final sugg = [
      context.tr('What is HbA1c?', 'يعني إيه HbA1c؟'),
      context.tr('What is my latest blood pressure?', 'آخر ضغط ليا كام؟'),
      context.tr('Questions to ask my doctor about high cholesterol', 'أسئلة أسألها للدكتور عن الكوليسترول'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Health assistant', 'المساعد الصحي')), actions: [
        IconButton(tooltip: context.tr('New chat', 'محادثة جديدة'), icon: const Icon(Icons.add_comment_outlined), onPressed: () => setState(() { _chat = null; _msgs = []; })),
        IconButton(tooltip: context.tr('Delete chats', 'مسح المحادثات'), icon: const Icon(Icons.delete_outline), onPressed: () async {
          if (await confirmDialog(context, context.tr('Delete all chats?', 'مسح كل المحادثات؟'), '')) {
            final db = ref.read(dbProvider)!;
            await db.d.delete('msgs'); await db.d.delete('chats');
            setState(() { _chat = null; _msgs = []; });
          }
        }),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 0), child: FlagChip('watch', context.tr('Rule-based helper, not an AI doctor. It explains terms and reads your saved data. It does not diagnose or advise medicines. In an emergency call 123.', 'مساعد قائم على قواعد مش دكتور ذكاء اصطناعي. بيشرح المصطلحات وبيقرا بياناتك المحفوظة. مابيشخصش ومابيوصفش أدوية. في الطوارئ اتصل 123.'))),
        Expanded(
          child: _msgs.isEmpty
              ? ListView(padding: const EdgeInsets.all(16), children: [
                  Text(context.tr('Try asking:', 'جرب تسأل:'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  for (final s in sugg) Padding(padding: const EdgeInsets.only(top: 8), child: ActionChip(label: Text(s), onPressed: () => _send(s))),
                ])
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  itemCount: _msgs.length,
                  itemBuilder: (c, i) {
                    final m = _msgs[i];
                    final role = m['role'];
                    final me = role == 'user';
                    final urgent = role == 'urgent';
                    return Align(
                      alignment: me ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(c).size.width * 0.84),
                        decoration: BoxDecoration(
                          color: urgent ? Brand.bad.withValues(alpha: 0.14) : me ? Brand.blue : Theme.of(c).cardColor,
                          border: urgent ? Border.all(color: Brand.bad) : null,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: SelectableText('${m['text']}', style: TextStyle(color: me ? Colors.white : null, height: 1.4)),
                      ),
                    );
                  }),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(children: [
              Expanded(child: TextField(controller: _ctl, textInputAction: TextInputAction.send, onSubmitted: _send, decoration: InputDecoration(hintText: context.tr('Ask about a term or your data', 'اسأل عن مصطلح أو بياناتك')))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _busy ? null : () => _send(_ctl.text), icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}
