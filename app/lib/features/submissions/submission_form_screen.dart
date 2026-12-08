import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/sync_messages.dart';
import '../../core/providers.dart';
import '../../core/search/transpose.dart';
import '../../l10n/l10n.dart';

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
    final l10n = context.l10n;
    if (!_formKey.currentState!.validate()) return;
    final stanzas = _stanzas();
    if (stanzas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.needStanza)),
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
            wasAuthorized && !failed ? l10n.submitted : l10n.savedOffline,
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
                ? l10n.savedSyncFailed(localizeApiError(l10n, error))
                : l10n.saveFailed(localizeApiError(l10n, error)),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = ref.watch(serverSessionProvider);
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.newSubmission)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Text(
              session.isAuthorized
                  ? l10n.submissionAuthorizedHint
                  : l10n.submissionOfflineHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.songTitleLabel,
                hintText: l10n.songTitleHint,
              ),
              validator: (value) => value == null || value.trim().length < 2
                  ? l10n.songTitleRequired
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _key,
              decoration: InputDecoration(labelText: l10n.keyLabel),
              items: kAllKeys
                  .map((key) => DropdownMenuItem(value: key, child: Text(key)))
                  .toList(),
              onChanged: (value) => setState(() => _key = value ?? _key),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tags,
              decoration: InputDecoration(
                labelText: l10n.tagsLabel,
                hintText: l10n.tagsHint,
                helperText: l10n.tagsHelper,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _lyrics,
              minLines: 10,
              maxLines: 30,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.lyricsLabel,
                hintText: l10n.lyricsHint,
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().length < 10
                  ? l10n.lyricsRequired
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.publishingNote,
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
              label: Text(_saving ? l10n.saving : l10n.send),
            ),
          ],
        ),
      ),
    );
  }
}
