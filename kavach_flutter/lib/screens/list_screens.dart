// material.dart is deprecated in Flutter 3.50 in favour of the
// material_ui package; kept until that package is stable for all targets.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kavach_client/kavach_client.dart';
import 'package:url_launcher/url_launcher.dart';

import '../client.dart';
import '../services/voice_service.dart';
import '../widgets/common.dart';

Color verdictColor(String v) => switch (v) {
  'FRAUD' || 'SOS' => KavachColors.danger,
  'RISKY' => KavachColors.amber,
  _ => KavachColors.safe,
};

IconData verdictIcon(String v) => switch (v) {
  'SOS' => Icons.sos,
  'FRAUD' => Icons.dangerous,
  'RISKY' => Icons.warning_amber,
  _ => Icons.check_circle,
};

/// Family view: SOS / RISKY / FRAUD alerts with location, call, share.
class FamilyAlertsScreen extends StatefulWidget {
  const FamilyAlertsScreen({super.key});

  @override
  State<FamilyAlertsScreen> createState() => _FamilyAlertsScreenState();
}

class _FamilyAlertsScreenState extends State<FamilyAlertsScreen> {
  late Future<List<FamilyAlert>> _future;

  @override
  void initState() {
    super.initState();
    _future = client.raksha.listAlerts();
  }

  void _refresh() => setState(() => _future = client.raksha.listAlerts());

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Family Alerts',
      helpText:
          'Yahan SOS aur fraud alerts dikhte hain. Alert dabao to sunai dega. '
          'Call button se family ko phone karo.',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: BigButton(
                    icon: Icons.call,
                    label: 'Call Family',
                    color: KavachColors.safe,
                    onTap: callFamily,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: BigButton(
                    icon: Icons.refresh,
                    label: 'Refresh',
                    onTap: _refresh,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<FamilyAlert>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Text(
                      'Server se connect nahi hua: ${snap.error}',
                      style: const TextStyle(fontSize: 18),
                    ),
                  );
                }
                final alerts = snap.data ?? [];
                if (alerts.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield, size: 80, color: KavachColors.teal),
                        SizedBox(height: 12),
                        Text(
                          'Koi alert nahi. Sab safe hai.',
                          style: TextStyle(fontSize: 21),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: alerts.length,
                  itemBuilder: (context, i) {
                    final a = alerts[i];
                    final location = a.locationText ?? '';
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ListTile(
                        leading: Icon(
                          verdictIcon(a.verdict),
                          color: verdictColor(a.verdict),
                          size: 40,
                        ),
                        title: Text(
                          a.message,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: a.seen
                                ? FontWeight.normal
                                : FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${a.verdict} • ${a.createdAt.toLocal()}'
                          '${location.isEmpty ? '' : '\nLocation: $location'}',
                          style: const TextStyle(fontSize: 15),
                        ),
                        isThreeLine: location.isNotEmpty,
                        onTap: () => say('${a.verdict}. ${a.message}'),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Alert options',
                          onSelected: (v) async {
                            if (v == 'seen' && a.id != null) {
                              await client.raksha.markAlertSeen(a.id!);
                              _refresh();
                            } else if (v == 'copy') {
                              await Clipboard.setData(
                                ClipboardData(
                                  text:
                                      'Kavach ${a.verdict}: ${a.message} '
                                      '$location',
                                ),
                              );
                              await say('Alert copy ho gaya. Share kar do.');
                            } else if (v == 'map' && location.isNotEmpty) {
                              final url = location.split(' ').last;
                              await launchUrl(Uri.parse(url));
                            }
                          },
                          itemBuilder: (_) => [
                            if (!a.seen)
                              const PopupMenuItem(
                                value: 'seen',
                                child: ListTile(
                                  leading: Icon(Icons.done_all),
                                  title: Text('Seen mark karo'),
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'copy',
                              child: ListTile(
                                leading: Icon(Icons.share),
                                title: Text('Share text copy karo'),
                              ),
                            ),
                            if (location.isNotEmpty)
                              const PopupMenuItem(
                                value: 'map',
                                child: ListTile(
                                  leading: Icon(Icons.map),
                                  title: Text('Map mein kholo'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Past scans/checks with verdict filter chips.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'ALL';
  late Future<List<ScanRecord>> _future;

  @override
  void initState() {
    super.initState();
    _future = client.raksha.listHistory();
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'History',
      helpText:
          'Purane scan yahan hain. Upar ke button se SAFE, RISKY ya '
          'FRAUD alag dekho. Kisi par dabao to sunai dega.',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: [
                for (final f in ['ALL', 'SAFE', 'RISKY', 'FRAUD'])
                  ChoiceChip(
                    avatar: Icon(
                      f == 'ALL' ? Icons.list : verdictIcon(f),
                      size: 18,
                    ),
                    label: Text(f, style: const TextStyle(fontSize: 17)),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ScanRecord>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Text(
                      'Server se connect nahi hua: ${snap.error}',
                      style: const TextStyle(fontSize: 18),
                    ),
                  );
                }
                final rows = (snap.data ?? [])
                    .where((r) => _filter == 'ALL' || r.verdict == _filter)
                    .toList();
                if (rows.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history, size: 80, color: Colors.grey),
                        SizedBox(height: 12),
                        Text(
                          'Is filter mein koi scan nahi.',
                          style: TextStyle(fontSize: 20),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final r = rows[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: verdictColor(r.verdict),
                        child: Icon(
                          verdictIcon(r.verdict),
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        r.summary.replaceAll('\n', ' '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17),
                      ),
                      subtitle: Text(
                        '${r.verdict} • ${r.mode} • ${r.inputType} • '
                        '${r.createdAt.toLocal()}',
                      ),
                      onTap: () => say(
                        '${r.verdict}. ${r.summary.replaceAll('\n', '. ')}',
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
