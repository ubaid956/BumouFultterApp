import 'package:flutter/material.dart';
import 'package:app/Utils/network_logger.dart';

/// A widget that wraps the app with the network logger overlay
class NetworkLoggerWrapper extends StatelessWidget {
  final Widget child;
  
  const NetworkLoggerWrapper({Key? key, required this.child}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return NetworkLoggerOverlay(child: child);
  }
}
