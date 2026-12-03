import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

class SensorDemoPage extends StatefulWidget {
  const SensorDemoPage({super.key});

  @override
  State<SensorDemoPage> createState() => _SensorDemoPageState();
}

class _SensorDemoPageState extends State<SensorDemoPage> {
  StreamSubscription<UserAccelerometerEvent>? _subscription;
  String _reading = 'Gerakkan ponsel secara perlahan.';

  @override
  void initState() {
    super.initState();
    _subscription = userAccelerometerEvents.listen(
      (event) {
        if (!mounted) return;
        setState(() {
          _reading = 'x: ${event.x.toStringAsFixed(2)} | '
              'y: ${event.y.toStringAsFixed(2)} | '
              'z: ${event.z.toStringAsFixed(2)} m/s²';
        });
      },
      onError: (Object error) {
        if (mounted) {
          setState(() => _reading = 'Sensor tidak tersedia: $error');
        }
      },
      cancelOnError: true,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Demo Accelerometer')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.screen_rotation, size: 48),
                const SizedBox(height: 16),
                Text(_reading, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
}
