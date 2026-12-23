import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/desktop/pages/connection_page.dart';

/// The registration status and incoming session status are intentionally
/// separate. An unavailable IPC response must never appear as "disconnected".
class MasotechHomePage extends StatefulWidget {
  const MasotechHomePage({super.key});

  @override
  State<MasotechHomePage> createState() => _MasotechHomePageState();
}

class _MasotechHomePageState extends State<MasotechHomePage> {
  static const navy = Color(0xFF00102E);
  static const blue = Color(0xFF175CA9);
  String _session = 'unknown';
  Timer? _timer;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    _refresh();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  Future<void> _refresh() async {
    if (_polling) return;
    _polling = true;
    try {
      final result = await bind
          .mainGetCommon(key: 'masotech-session-state')
          .timeout(const Duration(seconds: 3));
      if (mounted) {
        setState(() {
          _session = ['active', 'request', 'idle'].contains(result)
              ? result
              : 'unknown';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _session = 'unknown');
    } finally {
      _polling = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = gFFI.serverModel;
    return Theme(
      data: ThemeData.light().copyWith(
        colorScheme: const ColorScheme.light(primary: blue),
      ),
      child: ColoredBox(
        color: const Color(0xFFF3F6FA),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(children: [
                Icon(Icons.support_agent, color: blue, size: 32),
                SizedBox(width: 10),
                Text('MASOTECH', style: TextStyle(
                    color: navy, fontSize: 24, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 4),
              const Text('Fjärrsupport', style: TextStyle(
                  color: navy, fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              _status(),
              const SizedBox(height: 12),
              _panel(Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('1. Uppge ditt support-ID', style: TextStyle(
                    fontWeight: FontWeight.bold, color: navy, fontSize: 14)),
                  const SizedBox(height: 6),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: model.serverId,
                    builder: (context, value, _) => Row(children: [
                      Expanded(child: SelectableText(value.text,
                        style: const TextStyle(fontSize: 25,
                          fontWeight: FontWeight.w700, color: navy))),
                      IconButton(
                        tooltip: 'Kopiera ID',
                        icon: const Icon(Icons.copy, color: blue),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: value.text));
                          showToast('ID kopierat');
                        },
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  const Text('2. Godkänn supportförfrågan',
                      style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
                  const SizedBox(height: 4),
                  const Text('Kontrollera vem som vill ansluta och välj Tillåt.'),
                  const SizedBox(height: 10),
                  const Text('3. Avsluta när du vill',
                      style: TextStyle(fontWeight: FontWeight.bold, color: navy)),
                  const SizedBox(height: 4),
                  const Text('Använd den röda knappen i supportfönstret.'),
                ],
              )),
              const SizedBox(height: 10),
              const Text('Kontakt med supportservern:',
                  style: TextStyle(color: Color(0xFF333C4B), fontSize: 12)),
              const OnlineStatusWidget(),
              const SizedBox(height: 4),
              const Text('masotech.se  •  Baserat på RustDesk (AGPL-3.0)',
                  style: TextStyle(color: Color(0xFF333C4B), fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _panel(Widget child) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFDCE3EE))),
    child: child,
  );

  Widget _status() {
    final active = _session == 'active';
    final request = _session == 'request';
    final idle = _session == 'idle';
    final color = active ? const Color(0xFF08783E)
        : request ? const Color(0xFF9A5200)
        : idle ? const Color(0xFF333C4B) : const Color(0xFF934600);
    final background = active ? const Color(0xFFE7F7ED)
        : request ? const Color(0xFFFFF1D9)
        : idle ? const Color(0xFFE8EDF4) : const Color(0xFFFFF1D9);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(.4))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(active ? Icons.monitor : request ? Icons.notifications_active
              : idle ? Icons.link_off : Icons.warning_amber, color: color),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(active ? 'SUPPORT PÅGÅR'
                    : request ? 'ANSLUTNING PÅGÅR'
                    : idle ? 'INGEN ANSLUTEN' : 'STATUS OKÄND',
                    style: TextStyle(color: color, fontSize: 15,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(active ? 'En godkänd session är aktiv. Avsluta i supportfönstret.'
                    : request ? 'Kontrollera om du fått en förfrågan i supportfönstret.'
                    : idle ? 'Ingen godkänd fjärrsession just nu.'
                    : 'Kan inte läsa sessionen. Kontrollera supportfönstret.',
                    style: TextStyle(color: color, fontSize: 13)),
              ])),
        ]),
      ),
    );
  }
}
