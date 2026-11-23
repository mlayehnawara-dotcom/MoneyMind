import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/components.dart';
import 'coach_engine.dart';

class CoachPage extends ConsumerStatefulWidget {
  const CoachPage({super.key});
  @override
  ConsumerState<CoachPage> createState() => _CoachPageState();
}

class _CoachPageState extends ConsumerState<CoachPage> {
  final controller = TextEditingController();
  final scroll = ScrollController();
  final messages = <({bool user, CoachReply reply})>[];
  @override
  void dispose() {
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  void send([String? suggestion]) {
    final text = (suggestion ?? controller.text).trim();
    final ledger = ref.read(ledgerProvider).asData?.value;
    if (text.isEmpty || ledger == null) return;
    setState(() {
      messages.add((user: true, reply: CoachReply(text)));
      messages.add((
        user: false,
        reply: CoachEngine.answer(text, ledger, DateTime.now()),
      ));
      controller.clear();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 20 : 36),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 850),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeading(
              'Un peu de recul. Beaucoup de clarté.',
              'Votre coach financier · calculs locaux · sans LLM',
            ),
            Expanded(
              child: messages.isEmpty
                  ? SingleChildScrollView(
                      child: Panel(
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            const BrandMark(size: 64),
                            const SizedBox(height: 24),
                            const Text(
                              'Parlons de vos projets.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Je m’appuie sur vos opérations réelles pour vous aider à y voir plus clair. Posez votre première question.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Palette.muted,
                                fontSize: 13,
                                height: 1.8,
                              ),
                            ),
                            const SizedBox(height: 24),
                            for (final suggestion in [
                              'Combien ai-je dépensé cette semaine ?',
                              'Quelle catégorie consomme le plus ?',
                              'Comment économiser 200 DT ?',
                              'Puis-je acheter un ordinateur à 2 000 DT ?',
                            ])
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: () => send(suggestion),
                                    child: Text(
                                      suggestion,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: scroll,
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        return Align(
                          alignment: message.user
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 610),
                            margin: const EdgeInsets.only(bottom: 18),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: message.user
                                  ? Palette.purple.withValues(alpha: .18)
                                  : Theme.of(context).colorScheme.surface,
                              border: Border.all(
                                color: message.user
                                    ? Palette.violet.withValues(alpha: .2)
                                    : Theme.of(context).dividerColor,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!message.user) ...[
                                  const Eyebrow(
                                    'MoneyMind · analyse locale',
                                    color: Palette.violet,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                SelectableText(
                                  message.reply.text,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.8,
                                  ),
                                ),
                                if (message.reply.path != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: TextButton(
                                      onPressed: () =>
                                          context.go(message.reply.path!),
                                      child: Text('${message.reply.action}  ›'),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              onSubmitted: (_) => send(),
              textInputAction: TextInputAction.send,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: 'Votre question financière…',
                counterText: '',
                prefixIcon: const Icon(Icons.auto_awesome_outlined, size: 20),
                suffixIcon: IconButton(
                  tooltip: 'Envoyer ma question',
                  onPressed: send,
                  icon: const Icon(
                    Icons.arrow_upward_rounded,
                    color: Palette.violet,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Assistant à règles explicables. Les réponses dépendent de la qualité de votre registre.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Palette.muted, fontSize: 9),
            ),
          ],
        ),
      ),
    ),
  );
}
