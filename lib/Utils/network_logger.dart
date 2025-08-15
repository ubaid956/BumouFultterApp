import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart' as dio;
import 'package:socket_io_client/socket_io_client.dart' as io;

/// A class to manage network logs (HTTP requests and Socket events)
class NetworkLogger extends GetxController {
  static final NetworkLogger _instance = NetworkLogger._internal();
  factory NetworkLogger() => _instance;
  NetworkLogger._internal();

  // Observable list of network logs
  final RxList<NetworkLog> logs = <NetworkLog>[].obs;

  // Maximum number of logs to keep
  final int maxLogs = 100;

  // Show/hide the logger UI
  final RxBool isVisible = false.obs;

  // Add a network log
  void addLog(NetworkLog log) {
    logs.insert(0, log);
    if (logs.length > maxLogs) {
      logs.removeLast();
    }
  }

  // Clear all logs
  void clearLogs() {
    logs.clear();
  }

  // Toggle visibility of the logger UI
  void toggleVisibility() {
    isVisible.value = !isVisible.value;
  }
}

/// Model class for network logs
class NetworkLog {
  final NetworkLogType type;
  final String url;
  final DateTime timestamp;
  final Map<String, dynamic>? headers;
  final dynamic requestData;
  final dynamic responseData;
  final int? statusCode;
  final String? method;
  final String? errorMessage;
  final Duration? duration;
  final String? socketEvent;

  NetworkLog({
    required this.type,
    required this.url,
    required this.timestamp,
    this.headers,
    this.requestData,
    this.responseData,
    this.statusCode,
    this.method,
    this.errorMessage,
    this.duration,
    this.socketEvent,
  });

  String get formattedTime =>
      '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}';

  String get formattedDuration =>
      duration != null ? '${duration!.inMilliseconds}ms' : 'N/A';

  Color get statusColor {
    if (type == NetworkLogType.socketEmit ||
        type == NetworkLogType.socketEvent) {
      return Colors.purple;
    }

    if (errorMessage != null) {
      return Colors.red;
    }

    if (statusCode == null) {
      return Colors.grey;
    }

    if (statusCode! >= 200 && statusCode! < 300) {
      return Colors.green;
    } else if (statusCode! >= 300 && statusCode! < 400) {
      return Colors.blue;
    } else if (statusCode! >= 400 && statusCode! < 500) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }
}

/// Types of network logs
enum NetworkLogType {
  request,
  response,
  error,
  socketEmit,
  socketEvent,
}

/// Dio Interceptor for logging HTTP requests and responses
class DioLoggerInterceptor extends dio.Interceptor {
  @override
  void onRequest(
      dio.RequestOptions options, dio.RequestInterceptorHandler handler) {
    final startTime = DateTime.now();
    options.extra['startTime'] = startTime;

    // Log the request
    NetworkLogger().addLog(NetworkLog(
      type: NetworkLogType.request,
      url: options.uri.toString(),
      timestamp: startTime,
      headers: options.headers,
      method: options.method,
      requestData: options.data,
    ));

    developer.log('🌐 REQUEST[${options.method}] => PATH: ${options.uri}');
    developer.log('Headers: ${options.headers}');
    developer.log('Data: ${options.data}');

    return super.onRequest(options, handler);
  }

  @override
  void onResponse(
      dio.Response response, dio.ResponseInterceptorHandler handler) {
    final startTime = response.requestOptions.extra['startTime'] as DateTime;
    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);

    // Log the response
    NetworkLogger().addLog(NetworkLog(
      type: NetworkLogType.response,
      url: response.requestOptions.uri.toString(),
      timestamp: endTime,
      headers: response.headers.map,
      method: response.requestOptions.method,
      requestData: response.requestOptions.data,
      responseData: response.data,
      statusCode: response.statusCode,
      duration: duration,
    ));

    developer.log(
        '🌐 RESPONSE[${response.statusCode}] => PATH: ${response.requestOptions.uri}');
    developer.log('Duration: ${duration.inMilliseconds}ms');
    developer.log('Response: ${response.data}');

    return super.onResponse(response, handler);
  }

  @override
  void onError(dio.DioException err, dio.ErrorInterceptorHandler handler) {
    final startTime = err.requestOptions.extra['startTime'] as DateTime;
    final endTime = DateTime.now();
    final duration = endTime.difference(startTime);

    // Log the error
    NetworkLogger().addLog(NetworkLog(
      type: NetworkLogType.error,
      url: err.requestOptions.uri.toString(),
      timestamp: endTime,
      headers: err.requestOptions.headers,
      method: err.requestOptions.method,
      requestData: err.requestOptions.data,
      responseData: err.response?.data,
      statusCode: err.response?.statusCode,
      errorMessage: err.message,
      duration: duration,
    ));

    developer.log(
        '🌐 ERROR[${err.response?.statusCode}] => PATH: ${err.requestOptions.uri}');
    developer.log('Duration: ${duration.inMilliseconds}ms');
    developer.log('Error: ${err.message}');

    return super.onError(err, handler);
  }
}

/// Socket.IO wrapper for logging socket events
class SocketLoggerWrapper {
  final io.Socket socket;

  SocketLoggerWrapper(this.socket) {
    _setupListeners();
  }

  void _setupListeners() {
    // Listen to all events for logging purposes
    socket.onAny((event, data) {
      // Log the event
      NetworkLogger().addLog(NetworkLog(
        type: NetworkLogType.socketEvent,
        url: socket.io.uri.toString(),
        timestamp: DateTime.now(),
        socketEvent: event,
        responseData: _formatData(data),
      ));

      developer.log('🔌 SOCKET EVENT => EVENT: $event');
      developer.log('Data: ${_formatData(data)}');
    });
  }

  // Proxy all methods to the underlying socket but add logging

  void emit(String event, [dynamic data]) {
    // Log the emit
    NetworkLogger().addLog(NetworkLog(
      type: NetworkLogType.socketEmit,
      url: socket.io.uri.toString(),
      timestamp: DateTime.now(),
      socketEvent: event,
      requestData: _formatData(data),
    ));

    developer.log('🔌 SOCKET EMIT => EVENT: $event');
    developer.log('Data: ${_formatData(data)}');

    // Call the original emit method
    socket.emit(event, data);
  }

  dynamic emitWithAck(String event, dynamic data, {Function? ack}) {
    // Log the emit
    NetworkLogger().addLog(NetworkLog(
      type: NetworkLogType.socketEmit,
      url: socket.io.uri.toString(),
      timestamp: DateTime.now(),
      socketEvent: event,
      requestData: _formatData(data),
    ));

    developer.log('🔌 SOCKET EMIT WITH ACK => EVENT: $event');
    developer.log('Data: ${_formatData(data)}');

    // Call the original emit method
    return socket.emitWithAck(event, data, ack: ack);
  }

  // void on(String event, Function callback) {
  //   socket.on(event, callback);
  // }
  //
  // void onConnect(Function callback) {
  //   socket.onConnect(callback);
  // }
  //
  // void onDisconnect(Function callback) {
  //   socket.onDisconnect(callback);
  // }
  //
  // void onError(Function callback) {
  //   socket.onError(callback);
  // }
  //
  // void onConnectError(Function callback) {
  //   socket.onConnectError(callback);
  // }
  //
  // void onReconnect(Function callback) {
  //   socket.onReconnect(callback);
  // }

  // void onReconnectAttempt(Function callback) {
  //   socket.onReconnectAttempt(callback);
  // }
  //
  // void onReconnectError(Function callback) {
  //   socket.onReconnectError(callback);
  // }

  bool get connected => socket.connected;

  void disconnect() {
    socket.disconnect();
  }

  void dispose() {
    socket.dispose();
  }

  void close() {
    socket.close();
  }

  void clearListeners() {
    socket.clearListeners();
  }

  void off(String event) {
    socket.off(event);
  }

  dynamic _formatData(dynamic data) {
    if (data == null) return null;
    try {
      if (data is Map || data is List) {
        return data;
      } else {
        return data.toString();
      }
    } catch (e) {
      return data.toString();
    }
  }
}

/// UI Widget to display network logs
class NetworkLoggerOverlay extends StatelessWidget {
  final Widget child;

  const NetworkLoggerOverlay({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Obx(() => NetworkLogger().isVisible.value
            ? _buildLoggerUI()
            : _buildToggleButton()),
      ],
    );
  }

  Widget _buildToggleButton() {
    return Positioned(
      right: 16,
      bottom: 100,
      child: FloatingActionButton(
        mini: true,
        backgroundColor: Colors.black.withOpacity(0.7),
        child: const Icon(Icons.wifi, color: Colors.white),
        onPressed: () => NetworkLogger().toggleVisibility(),
      ),
    );
  }

  Widget _buildLoggerUI() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 400,
      child: Container(
        color: Colors.black.withOpacity(0.9),
        child: Column(
          children: [
            _buildLoggerHeader(),
            Expanded(
              child: Obx(() => ListView.builder(
                    itemCount: NetworkLogger().logs.length,
                    itemBuilder: (context, index) {
                      final log = NetworkLogger().logs[index];
                      return _buildLogItem(log);
                    },
                  )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoggerHeader() {
    return Container(
      height: 50,
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Text(
            'Network Logger',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.white),
            onPressed: () => NetworkLogger().clearLogs(),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => NetworkLogger().toggleVisibility(),
          ),
        ],
      ),
    );
  }

  Widget _buildLogItem(NetworkLog log) {
    return ExpansionTile(
      leading: _buildLogTypeIcon(log),
      title: Text(
        _getLogTitle(log),
        style: TextStyle(color: log.statusColor, fontSize: 14),
      ),
      subtitle: Text(
        '${log.formattedTime} ${log.formattedDuration}',
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      collapsedIconColor: Colors.white,
      iconColor: Colors.white,
      children: [
        _buildLogDetails(log),
      ],
    );
  }

  Widget _buildLogTypeIcon(NetworkLog log) {
    IconData iconData;

    switch (log.type) {
      case NetworkLogType.request:
        iconData = Icons.arrow_upward;
        break;
      case NetworkLogType.response:
        iconData = Icons.arrow_downward;
        break;
      case NetworkLogType.error:
        iconData = Icons.error_outline;
        break;
      case NetworkLogType.socketEmit:
        iconData = Icons.send;
        break;
      case NetworkLogType.socketEvent:
        iconData = Icons.bolt;
        break;
    }

    return Icon(iconData, color: log.statusColor);
  }

  String _getLogTitle(NetworkLog log) {
    switch (log.type) {
      case NetworkLogType.request:
        return '${log.method} ${_getEndpoint(log.url)}';
      case NetworkLogType.response:
        return '${log.statusCode} ${_getEndpoint(log.url)}';
      case NetworkLogType.error:
        return '${log.statusCode ?? "ERROR"} ${_getEndpoint(log.url)}';
      case NetworkLogType.socketEmit:
        return 'EMIT: ${log.socketEvent}';
      case NetworkLogType.socketEvent:
        return 'EVENT: ${log.socketEvent}';
    }
  }

  String _getEndpoint(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.path;
    } catch (e) {
      return url;
    }
  }

  Widget _buildLogDetails(NetworkLog log) {
    return Container(
      padding: const EdgeInsets.all(8),
      color: Colors.black,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('URL: ${log.url}',
              style: const TextStyle(color: Colors.white, fontSize: 12)),
          const SizedBox(height: 4),
          if (log.headers != null) ...[
            const Text('Headers:',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
            Text(_prettyJson(log.headers),
                style: const TextStyle(color: Colors.lightBlue, fontSize: 12)),
            const SizedBox(height: 4),
          ],
          if (log.requestData != null) ...[
            const Text('Request:',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
            Text(_prettyJson(log.requestData),
                style: const TextStyle(color: Colors.green, fontSize: 12)),
            const SizedBox(height: 4),
          ],
          if (log.responseData != null) ...[
            const Text('Response:',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
            Text(_prettyJson(log.responseData),
                style: const TextStyle(color: Colors.orange, fontSize: 12)),
            const SizedBox(height: 4),
          ],
          if (log.errorMessage != null) ...[
            const Text('Error:',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
            Text(log.errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  String _prettyJson(dynamic json) {
    try {
      if (json is Map || json is List) {
        const encoder = JsonEncoder.withIndent('  ');
        return encoder.convert(json);
      } else {
        return json.toString();
      }
    } catch (e) {
      return json.toString();
    }
  }
}
