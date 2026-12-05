import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/search/transpose.dart';

class SubmissionFormScreen extends ConsumerStatefulWidget {
  const SubmissionFormScreen({super.key});

  @override
  ConsumerState<SubmissionFormScreen> createState() =>
      _SubmissionFormScreenState();
}

class _SubmissionFormScreenState extends ConsumerState<SubmissionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _tags = TextEditingController();
  final _lyrics = TextEditingController();
  String _key = 'G';
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _tags.dispose();
    _lyrics.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _stanzas() {
    final blocks = _lyrics.text
        .trim()
        .split(RegExp(r'\n\s*\n'))
        .where((block) => block.trim().isNotEmpty);

    return blocks.map((block) {
      final lines = block
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      return <String, dynamic>{'type': 'stanza', 'lines': lines};
    }).toList();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final stanzas = _stanzas();
    if (stanzas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Добавьте хотя бы один куплет.')),
      );
      return;
    }

    setState(() => _saving = true);
    var saved = false;
    try {
      final repository = ref.read(submissionRepositoryProvider);
      await repository.create(
        type: 'song_text',
        status: 'queued',
        payload: {
          'title': _title.text.trim(),
          'key': _key,
          'tags': _tags.text
              .split(',')
              .map((tag) => tag.trim())
              .where((tag) => tag.isNotEmpty)
              .toList(),
          'stanzas': stanzas,
        },
      );
      saved = true;
      ref.invalidate(submissionsProvider);
      ref.invalidate(pendingSubmissionsProvider);

      final wasAuthorized = ref.read(serverSessionProvider).isAuthorized;
      if (wasAuthorized) {
        await ref.read(syncControllerProvider.notifier).sync();
      }
      final failed = wasAuthorized && ref.read(syncControllerProvider).hasError;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasAuthorized && !failed
                ? 'Заявка отправлена на проверку.'
                : 'Заявка сохранена. Отправится при следующей синхронизации.',
          ),
        ),
      );
      context.pop();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? 'Заявка сохранена, но синхронизация не удалась: $error'
                : 'Не удалось сохранить заявку: $error',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = ref.watch(serverSessionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Новая заявка')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text(
              session.isAuthorized
                  ? 'Заявка уйдёт редактору после нажатия «Отправить».'
                  : 'Сервер не подключён: заявка сохранится на устройстве и отправится '
                      'после подключения в разделе «Ещё».',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Название песни',
                hintText: 'Например: Великий Бог',
              ),
              validator: (value) => value == null || value.trim().length < 2
                  ? 'Введите название'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _key,
              decoration: const InputDecoration(labelText: 'Тональность'),
              items: kAllKeys
                  .map((key) => DropdownMenuItem(value: key, child: Text(key)))
                  .toList(),
              onChanged: (value) => setState(() => _key = value ?? _key),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tags,
              decoration: const InputDecoration(
                labelText: 'Темы',
                hintText: 'хвала, воскресение, молитва',
                helperText: 'Через запятую — помогает поиску',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lyrics,
              minLines: 10,
              maxLines: 30,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Текст песни',
                hintText: 'Куплеты отделяйте пустой строкой.',
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().length < 10
                  ? 'Введите текст песни'
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              'Публикуются только проверенные материалы. Указывайте автора и источник, '
              'если текст не ваш.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_saving ? 'Сохраняем…' : 'Отправить'),
            ),
          ],
        ),
      ),
    );
  }
}
