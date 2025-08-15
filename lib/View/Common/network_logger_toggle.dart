import 'package:flutter/material.dart';
import 'package:app/Utils/network_logger.dart';
import 'package:get/get.dart';

/// A floating button that can be added to any screen to toggle the network logger
class NetworkLoggerToggle extends StatelessWidget {
  const NetworkLoggerToggle({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 16,
      bottom: 100,
      child: FloatingActionButton.small(
        heroTag: 'networkLoggerToggle',
        backgroundColor: Colors.black.withOpacity(0.7),
        child: const Icon(Icons.wifi, color: Colors.white),
        onPressed: () => NetworkLogger().toggleVisibility(),
      ),
    );
  }
}

/// Extension method to add the network logger toggle to any screen
extension NetworkLoggerToggleExtension on Widget {
  Widget withNetworkLoggerToggle() {
    return Stack(
      children: [
        this,
        const NetworkLoggerToggle(),
      ],
    );
  }
}
