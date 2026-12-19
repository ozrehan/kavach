// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../services/api_keys.dart';
import '../services/voice_service.dart';
import 'common.dart';

/// Settings section: optional Gemini / Gnani API keys.
/// Keys stay in secure device storage, are shown masked, and are sent
/// only to your own Kavach server on the call that needs them.
/// Without a key here, the server `passwords.yaml` key (if any) is
/// used, and the local rules planner + offline voice still work.
class ApiKeysSection extends StatelessWidget {
  const ApiKeysSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: apiKeys,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'API Keys (optional)',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Keys stay in secure storage on this phone, never in code '
            'or Git. Gemini = smart agent brain, Gnani = voice. '
            'Without keys, the local planner and offline voice still work.',
            style: TextStyle(fontSize: 16, height: 1.45),
          ),
          const SizedBox(height: 14),
          const _ApiKeyField(
            kind: ApiKeyKind.gemini,
            hint: 'Paste Gemini key',
            help: 'From Google AI Studio',
          ),
          const SizedBox(height: 18),
          const _ApiKeyField(
            kind: ApiKeyKind.gnani,
            hint: 'Paste Gnani key',
            help: 'From the Gnani Voice dashboard',
          ),
        ],
      ),
    );
  }
}

class _ApiKeyField extends StatefulWidget {
  final ApiKeyKind kind;
  final String hint;
  final String help;
  const _ApiKeyField({
    required this.kind,
    required this.hint,
    required this.help,
  });

  @override
  State<_ApiKeyField> createState() => _ApiKeyFieldState();
}

class _ApiKeyFieldState extends State<_ApiKeyField> {
  final _controller = TextEditingController();
  bool _visible = false;
  bool _busy = false;
  String _status = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final raw = _controller.text;
    if (normalizeApiKey(raw).isEmpty) {
      setState(() => _status = 'Paste the key first, then tap Save.');
      return;
    }
    setState(() => _busy = true);
    try {
      await apiKeys.save(widget.kind, raw);
      _controller.clear();
      setState(() {
        _visible = false;
        _status = 'Saved: ${apiKeys.masked(widget.kind)}';
      });
      await say('${widget.kind.label} saved.');
    } catch (_) {
      setState(() => _status = 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    await apiKeys.remove(widget.kind);
    _controller.clear();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _visible = false;
      _status = 'Key removed.';
    });
    await say('${widget.kind.label} removed.');
  }

  @override
  Widget build(BuildContext context) {
    final saved = apiKeys.has(widget.kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.key, size: 26, color: KavachColors.teal),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.kind.label,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Text(
              saved ? apiKeys.masked(widget.kind) : 'Not saved',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: saved ? KavachColors.safe : KavachColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          widget.help,
          style: const TextStyle(fontSize: 15, color: KavachColors.muted),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _controller,
          obscureText: !_visible,
          autocorrect: false,
          enableSuggestions: false,
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(
            labelText: widget.kind.label,
            hintText: saved ? 'Paste a new key to replace it' : widget.hint,
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: Icon(_visible ? Icons.visibility_off : Icons.visibility),
              tooltip: _visible ? 'Hide key' : 'Show key',
              onPressed: () => setState(() => _visible = !_visible),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save),
                label: const Text('Save', style: TextStyle(fontSize: 18)),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy || !saved ? null : _remove,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remove', style: TextStyle(fontSize: 18)),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  foregroundColor: KavachColors.danger,
                ),
              ),
            ),
          ],
        ),
        if (_status.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_status, style: const TextStyle(fontSize: 16)),
        ],
      ],
    );
  }
}
