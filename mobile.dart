import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() => runApp(MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ThemeData.dark(useMaterial3: true),
  home: const Board(),
));

class Board extends StatefulWidget {
  const Board({super.key});
  @override
  State<Board> createState() => _BoardState();
}

class _BoardState extends State<Board> {
  bool busy = false;
  late final Timer timer;
  List<int>? bays;
  @override
  void initState() {
    super.initState();
    read();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => read());
  }

  Future<void> read() async {
    if (busy) return;
    busy = true;
    Socket? socket;
    List<int>? next;
    try {
      final client = await Socket.connect('127.0.0.1', 47321,
          timeout: const Duration(seconds: 2));
      socket = client;
      final message = await utf8.decoder.bind(client).join()
          .timeout(const Duration(seconds: 2));
      final values = List<int>.from(jsonDecode(message) as List);
      if (values.length == 24 && values.every((n) => n >= 0 && n <= 2)) {
        next = values;
      }
       } catch (_) {
      // Hide old counts if the desktop goes offline.
    } finally {
      socket?.destroy();
      busy = false;
    }
    if (mounted) setState(() => bays = next);
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = bays;
    const colors = [Color(0xff68e6c1), Color(0xfffa909a), Color(0xffffc76c)];
    const names = ['Free', 'Occupied', 'Held'];
    return Scaffold(
      backgroundColor: const Color(0xff0c203b),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
          const Text('CampusPark', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
          if (data == null)
            const Text('Waiting for live data. On your PC, open Bay guide and select Start Flutter feed. Keep the Android launcher running.')
          else ...[
            Wrap(spacing: 24, children: [
              for (int i = 0; i < 3; i++)
                Text('${names[i]}   ${data.where((v) => v == i).length}',
                  style: TextStyle(color: colors[i], fontSize: 20))
            ]),
            for (int zone = 0; zone < 3; zone++) ...[
              const SizedBox(height: 28),
              Text(['A   /   Cars preferred','B   /   Shared','C   /   Motorcycles preferred'][zone]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (int i = zone * 8; i < zone * 8 + 8; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    width: 91, height: 74, alignment: Alignment.center,
                    decoration: BoxDecoration(color: colors[data[i]], borderRadius: BorderRadius.circular(14)),
                    child: Text('${"ABC"[zone]}0${i%8+1}\n${names[data[i]]}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xff102344),fontWeight: FontWeight.bold)),
                  )
              ])
            ]
          ]
        ]),
      ))),
    );
  }
}
