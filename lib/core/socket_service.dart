import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'constants.dart';

typedef QueueEventCallback = void Function(Map<String, dynamic> payload);

class SocketService {
  io.Socket? _socket;
  int? _activeServiceId;
  int? _activeUserId;

  bool get isConnected => _socket?.connected ?? false;

  void connect({
    String? serverUrl,
    QueueEventCallback? onQueueUpdated,
    QueueEventCallback? onTokenCalled,
  }) {
    final target = serverUrl ?? AppConstants.defaultSocketUrl;
    if (_socket != null) {
      _socket!.dispose();
    }

    _socket = io.io(
      target,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket!.onConnect((_) {
      if (_activeServiceId != null) {
        _socket!.emit('join_service', {'serviceId': _activeServiceId});
      }
      if (_activeUserId != null) {
        _socket!.emit('join_user', {'userId': _activeUserId});
      }
    });

    _socket!.on('queue_updated', (data) {
      if (data is Map) {
        onQueueUpdated?.call(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('token_called', (data) {
      if (data is Map) {
        onTokenCalled?.call(Map<String, dynamic>.from(data));
      }
    });

    _socket!.onConnectError((err) {
      debugPrint('Socket connect info: $err');
    });

    _socket!.connect();
  }

  void joinService(int serviceId) {
    _activeServiceId = serviceId;
    if (_socket?.connected == true) {
      _socket!.emit('join_service', {'serviceId': serviceId});
    }
  }

  void leaveService(int serviceId) {
    if (_activeServiceId == serviceId) {
      _activeServiceId = null;
    }
    if (_socket?.connected == true) {
      _socket!.emit('leave_service', {'serviceId': serviceId});
    }
  }

  void joinUser(int userId) {
    _activeUserId = userId;
    if (_socket?.connected == true) {
      _socket!.emit('join_user', {'userId': userId});
    }
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _activeServiceId = null;
    _activeUserId = null;
  }
}
