// lib/widgets/backend_status_widget.dart

import 'package:flutter/material.dart';
import 'package:untitled/services/backend_launcher.dart';

class BackendStatusWidget extends StatefulWidget {
  const BackendStatusWidget({super.key});

  @override
  State<BackendStatusWidget> createState() => _BackendStatusWidgetState();
}

class _BackendStatusWidgetState extends State<BackendStatusWidget> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String>(
      stream: BackendLauncher.logs,
      builder: (context, snapshot) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: _isExpanded ? 200 : 60,
          child: Card(
            margin: const EdgeInsets.all(8),
            child: Column(
              children: [
                // Header
                ListTile(
                  leading: Icon(
                    BackendLauncher.isRunning ? Icons.cloud_done : Icons.cloud_off,
                    color: BackendLauncher.isRunning ? Colors.green : Colors.red,
                  ),
                  title: Text(
                    BackendLauncher.isRunning ? 'Backend Running' : 'Backend Stopped',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: BackendLauncher.isRunning ? Colors.green : Colors.red,
                    ),
                  ),
                  subtitle: Text(
                    BackendLauncher.isRunning 
                        ? 'Server is ready to handle requests'
                        : 'Server is not available',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(_isExpanded ? Icons.expand_less : Icons.expand_more),
                        onPressed: () {
                          setState(() {
                            _isExpanded = !_isExpanded;
                          });
                        },
                      ),
                      IconButton(
                        icon: Icon(BackendLauncher.isRunning ? Icons.stop : Icons.play_arrow),
                        onPressed: () async {
                          if (BackendLauncher.isRunning) {
                            await BackendLauncher.stopBackend();
                          } else {
                            await BackendLauncher.startBackend();
                          }
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                
                // Expanded logs section
                if (_isExpanded) ...[
                  const Divider(),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      child: snapshot.hasData
                          ? SingleChildScrollView(
                              child: Text(
                                snapshot.data!,
                                style: const TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : const Text('No logs available'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
} 