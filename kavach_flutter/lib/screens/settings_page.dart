import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../services/accessibility_service.dart';
import '../services/cursor_service.dart';
import '../services/permissions_service.dart';
import '../services/settings.dart';
import '../services/voice_service.dart';
import '../widgets/api_keys_section.dart';
import '../widgets/common.dart';

/// Settings: API keys, permissions, voice, cursor, display.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage>
    with WidgetsBindingObserver {
  bool _accessibilityOn = false;
  bool _overlayOn = false;
  bool _micOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    final a = await accessibilityService.isEnabled();
    final o = await cursorService.canDrawOverlays();
    final mic = await permissionsService.micGranted();
    if (mounted) {
      setState(() {
        _accessibilityOn = a;
        _overlayOn = o;
        _micOn = mic;
      });
    }
  }

  Widget _permissionRow(
    bool on,
    String label,
    String sub,
    VoidCallback open,
  ) {
    return ListTile(
      leading: Icon(
        on ? Icons.check_circle : Icons.cancel,
        size: 34,
        color: on ? KavachColors.safe : KavachColors.danger,
      ),
      title: Text(label),
      subtitle: Text(sub),
      trailing: on
          ? null
          : FilledButton(onPressed: open, child: const Text('Turn ON')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => PageScaffold(
        title: 'Settings',
        helpText:
            'API keys, phone-control permissions, voice language and '
            'speed, cursor, and display options.',
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ApiKeysSection(),
              const SizedBox(height: 24),
              const Text(
                'Permissions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              if (kIsWeb)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Phone-control permissions exist only in the '
                    'Android app.',
                    style: TextStyle(fontSize: 16),
                  ),
                )
              else ...[
                _permissionRow(
                  _accessibilityOn,
                  'Accessibility ${_accessibilityOn ? 'ON' : 'OFF'}',
                  'Read screen, tap, type, scroll in other apps',
                  () async {
                    await accessibilityService.openSettings();
                    unawaited(_checkPermissions());
                  },
                ),
                _permissionRow(
                  _overlayOn,
                  'Floating cursor ${_overlayOn ? 'ON' : 'OFF'}',
                  'Display over other apps',
                  () async {
                    await cursorService.openOverlaySettings();
                    unawaited(_checkPermissions());
                  },
                ),
                _permissionRow(
                  _micOn,
                  'Microphone ${_micOn ? 'ON' : 'OFF'}',
                  'Talk: speak your task',
                  () async {
                    await permissionsService.requestMic();
                  },
                ),
                TextButton.icon(
                  onPressed: _checkPermissions,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Check permissions'),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Voice language',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'en-IN', label: Text('English')),
                  ButtonSegment(value: 'hi-IN', label: Text('Hindi')),
                  ButtonSegment(value: 'te-IN', label: Text('Telugu')),
                ],
                selected: {settings.language},
                onSelectionChanged: (s) {
                  settings.setLanguage(s.first);
                  voiceService.speak(
                    settings.languageGreeting,
                    settings.language,
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Voice speed: ${settings.voiceSpeed.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 19),
              ),
              Slider(
                value: settings.voiceSpeed,
                min: 0.25,
                max: 0.8,
                divisions: 11,
                onChanged: (v) =>
                    settings.update(() => settings.voiceSpeed = v),
                onChangeEnd: (_) => say('Voice speed set.'),
              ),
              Text(
                'Text size: ${(settings.fontScale * 100).round()}%',
                style: const TextStyle(fontSize: 19),
              ),
              Slider(
                value: settings.fontScale,
                min: 0.8,
                max: 1.8,
                divisions: 10,
                onChanged: (v) => settings.update(() => settings.fontScale = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.contrast, size: 30),
                title: const Text(
                  'High contrast / dark mode',
                  style: TextStyle(fontSize: 19),
                ),
                value: settings.highContrast,
                onChanged: (v) =>
                    settings.update(() => settings.highContrast = v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.vibration, size: 30),
                title: const Text(
                  'Vibration (haptics)',
                  style: TextStyle(fontSize: 19),
                ),
                value: settings.haptics,
                onChanged: (v) => settings.update(() => settings.haptics = v),
              ),
              const SizedBox(height: 8),
              const Text(
                'Floating cursor speed',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  for (final speed in cursorSpeeds)
                    ButtonSegment(
                      value: speed,
                      label: Text(cursorSpeedLabel(speed)),
                    ),
                ],
                selected: {settings.cursorSpeed},
                onSelectionChanged: (choice) =>
                    settings.update(() => settings.cursorSpeed = choice.first),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.mouse, size: 30),
                title: const Text(
                  'Show floating cursor',
                  style: TextStyle(fontSize: 19),
                ),
                subtitle: const Text(
                  'Cursor glides to the button before each tap '
                  '(overlay permission needed)',
                ),
                value: settings.cursorEnabled,
                onChanged: (v) =>
                    settings.update(() => settings.cursorEnabled = v),
              ),
              if (!kIsWeb)
                OutlinedButton.icon(
                  onPressed: () async {
                    final ok = await cursorService.demo();
                    await say(
                      ok
                          ? 'Cursor demo done.'
                          : 'Cursor needs Display over other apps permission.',
                    );
                  },
                  icon: const Icon(Icons.mouse),
                  label: const Text('Test cursor'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
