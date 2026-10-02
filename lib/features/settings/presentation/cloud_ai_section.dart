import 'package:flutter/material.dart';

import '../../../core/security/app_logger.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../processing/data/cloud_ai_settings.dart';
import '../../processing/data/cloud_llm_client.dart';
import '../../processing/domain/llm_client.dart';

/// Settings for the optional cloud extraction: explanation, API key entry,
/// key status and removal, plus an optional connection test that sends a
/// synthetic, non-medical prompt.
class CloudAiSection extends StatefulWidget {
  const CloudAiSection({super.key, required this.settings, this.testClient});

  final CloudAiSettings settings;

  /// Client used by "Test connection". Defaults to a [CloudLlmClient] over
  /// [settings]; injectable for widget tests.
  final LlmClient? testClient;

  @override
  State<CloudAiSection> createState() => _CloudAiSectionState();
}

class _CloudAiSectionState extends State<CloudAiSection> {
  final _controller = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  bool _obscure = true;
  String? _maskedKey;
  String? _inputError;
  String? _testResult;
  bool _testOk = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final key = await widget.settings.getApiKey();
    if (!mounted) return;
    setState(() {
      _maskedKey = key == null ? null : CloudAiSettings.mask(key);
      _loading = false;
    });
  }

  Future<void> _save() async {
    final value = _controller.text.trim();
    if (!CloudAiSettings.isPlausibleKey(value)) {
      setState(() => _inputError = 'Enter a valid API key (no spaces).');
      return;
    }
    setState(() {
      _saving = true;
      _inputError = null;
    });
    try {
      await widget.settings.setApiKey(value);
      _controller.clear();
      AppLogger.event('cloud_ai.key_saved');
    } catch (e) {
      AppLogger.error('cloud_ai.key_save', e);
      if (mounted) {
        setState(() => _inputError = 'Could not save the key on this device.');
      }
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _testResult = null;
    });
    await _refresh();
  }

  Future<void> _remove() async {
    final confirmed = await showConfirmationDialog(
      context,
      title: 'Remove API key?',
      message: 'Cloud AI extraction will be unavailable until you add a key '
          'again. The key is deleted from this device only; it stays valid '
          'in your Anthropic account.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await widget.settings.deleteApiKey();
      AppLogger.event('cloud_ai.key_removed');
    } catch (e) {
      AppLogger.error('cloud_ai.key_remove', e);
    }
    if (!mounted) return;
    setState(() => _testResult = null);
    await _refresh();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final client = widget.testClient ?? CloudLlmClient(widget.settings);
    String result;
    var ok = false;
    try {
      // Synthetic, non-medical prompt: no user data is sent.
      await client.complete(
        system: 'You are a connection test. Reply with the single word OK.',
        prompt: 'Connection test.',
        maxOutputTokens: 16,
      );
      result = 'Connection works.';
      ok = true;
    } on LlmException catch (e) {
      result = 'Connection failed: ${e.message}.';
    } catch (e) {
      AppLogger.error('cloud_ai.test', e);
      result = 'Connection failed.';
    } finally {
      if (widget.testClient == null && client is CloudLlmClient) {
        client.close();
      }
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = result;
      _testOk = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Cloud AI extraction (optional)'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(
                      child: Icon(Icons.cloud_outlined,
                          color: AppColors.primary),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Cloud AI extraction (optional)',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Off by default. Only when you choose it for a specific '
                  'document is that document\'s extracted text (not the PDF '
                  'or image file) sent to Anthropic\'s Claude API to suggest '
                  'details, which you still review and confirm.',
                  style: secondary,
                ),
                const SizedBox(height: 8),
                Text(
                  'Requires your own Anthropic API key. Usage may be billed '
                  'to your Anthropic account. Don\'t use it for documents '
                  'you don\'t want to leave your phone.',
                  style: secondary,
                ),
                const SizedBox(height: 8),
                Text(
                  'The key is stored only in this device\'s secure storage '
                  '(Android Keystore / iOS Keychain).',
                  style: secondary,
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading API key status',
                      ),
                    ),
                  )
                else if (_maskedKey != null)
                  ..._savedKeyControls(theme)
                else
                  ..._keyEntryControls(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _savedKeyControls(ThemeData theme) {
    return [
      Semantics(
        liveRegion: true,
        label: 'API key saved, ending in ${_maskedKey!.substring(4)}',
        child: ExcludeSemantics(
          child: Row(
            children: [
              const Icon(Icons.check_circle_outline,
                  color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'API key saved ($_maskedKey)',
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          Tooltip(
            message: 'Send a short test message (no medical data)',
            child: SecondaryButton(
              label: _testing ? 'Testing…' : 'Test connection',
              icon: Icons.wifi_tethering,
              onPressed: _testing ? null : _test,
            ),
          ),
          Tooltip(
            message: 'Delete the API key from this device',
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.errorStrong,
                side: const BorderSide(color: AppColors.error),
                minimumSize: const Size(64, 48),
              ),
              onPressed: _testing ? null : _remove,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove key'),
            ),
          ),
        ],
      ),
      if (_testResult != null) ...[
        const SizedBox(height: 12),
        Semantics(
          liveRegion: true,
          child: Text(
            _testResult!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: _testOk ? AppColors.primary : AppColors.errorStrong,
            ),
          ),
        ),
      ],
    ];
  }

  List<Widget> _keyEntryControls() {
    return [
      TextField(
        controller: _controller,
        obscureText: _obscure,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        keyboardType: TextInputType.visiblePassword,
        autofillHints: const <String>[],
        decoration: InputDecoration(
          labelText: 'Anthropic API key',
          hintText: 'sk-ant-…',
          errorText: _inputError,
          suffixIcon: IconButton(
            tooltip: _obscure ? 'Show key' : 'Hide key',
            icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: 12),
      PrimaryButton(
        label: 'Save key',
        icon: Icons.key,
        loading: _saving,
        loadingLabel: 'Saving…',
        onPressed: _saving ? null : _save,
      ),
    ];
  }
}
