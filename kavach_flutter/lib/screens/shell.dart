// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'agent_page.dart';
import 'dyslexia_page.dart';
import 'home_page.dart';
import 'settings_page.dart';

/// App shell: Home (design page), Agent, Dyslexia Easy Reader, Settings.
class KavachShell extends StatefulWidget {
  const KavachShell({super.key});
  @override
  State<KavachShell> createState() => _KavachShellState();
}

class _KavachShellState extends State<KavachShell> {
  int _tab = 0;
  String? _agentCommand;
  bool _agentAutoListen = false;
  int _agentNonce = 0;

  void _openAgent({String? command, bool autoListen = false}) {
    setState(() {
      _agentCommand = command;
      _agentAutoListen = autoListen;
      _agentNonce++;
      _tab = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomePage(
            onTalk: () => _openAgent(autoListen: true),
            onTask: (command) => _openAgent(command: command),
          ),
          AgentPage(
            key: ValueKey('agent-$_agentNonce'),
            initialCommand: _agentCommand,
            autoListen: _agentAutoListen,
          ),
          const DyslexiaPage(),
          const SettingsPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy),
            label: 'Agent',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book),
            label: 'Dyslexia',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
