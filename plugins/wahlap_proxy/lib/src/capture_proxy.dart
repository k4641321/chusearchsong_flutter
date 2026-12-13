import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// 桌面端捕获代理：配合系统代理设置使用（等价于 Android 端的 VPN 劫持）。
///
/// 原理：授权链接把 redirect_uri 从 https 降级为 http，因此 OAuth 完成后的
/// token 回跳是明文 HTTP 请求。把它作为系统代理，即可在转发时捕获：
/// - 命中 tgk-wcaime.wahlap.com 的请求 → 捕获完整 URL → 返回“登录信息已获取”页
/// - 其余明文 HTTP → 直接转发（反向代理）
/// - HTTPS CONNECT → 盲转发隧道（不解密）
///
/// 用原始 ServerSocket 实现（HttpServer 不支持 CONNECT 方法）。
///
/// 实现注意：Socket 是单订阅流。这里对 client 只做一次 listen()，由
/// [_ProxyConnection] 内部的缓冲队列驱动“先读头、后透传”——绝不能在读完
/// 请求头后再次 pipe/listen client（会抛
/// "Bad state: Stream has already been listened to."）。
class CaptureProxy {
  CaptureProxy({
    required this.onAuthCaptured,
    this.onLog,
    this.port = 0,
  });

  /// 捕获到授权链接时的回调（完整 URL）。
  final void Function(String url) onAuthCaptured;

  final void Function(String log)? onLog;
  final int port;

  ServerSocket? _server;
  bool _running = false;
  bool _captured = false;

  bool get isRunning => _running;
  int get boundPort => _server?.port ?? 0;

  static const String redirectBody =
      '<html><body><h1>登录信息已获取,可关闭该窗口并请切回到更新器等待分数上传!'
      '</h1></body></html><script>alert(\'登录信息已获取,请切回到更新器等待分数上传!\');</script>';

  Future<void> start() async {
    if (_running) return;
    _server = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    _running = true;
    _captured = false;
    _server!.listen(_onConnection, onError: (Object e) => _log('proxy error: $e'));
    _log('捕获代理已启动: 127.0.0.1:${_server!.port}');
  }

  Future<void> stop() async {
    if (!_running) return;
    _running = false;
    await _server?.close();
    _server = null;
    _log('捕获代理已停止');
  }

  void _onConnection(Socket client) {
    client.handleError((Object e) {
      _log('client error: $e');
    });
    _ProxyConnection(this, client).handle();
  }

  void _log(String msg) {
    onLog?.call(msg);
  }
}

/// 单个代理连接。
///
/// 生命周期：
/// 1. 构造时立刻对 [client] 建立唯一一次 listen()，字节先进 [_pending]；
/// 2. 收到完整请求头（\r\n\r\n）后 [headerCompleter] 完成；
/// 3. [handle] 解析请求行并分流（CONNECT / 明文 HTTP）；
/// 4. 建立到真实服务器的 [remote] 后，把 [_pending] 写入 remote，
///    并令后续 client 字节直接透传给 remote（[_sink] = remote）。
class _ProxyConnection {
  _ProxyConnection(this.proxy, this.client);

  final CaptureProxy proxy;
  final Socket client;

  /// client 的唯一订阅。
  // ignore: unused_field
  StreamSubscription<List<int>>? _clientSub;

  /// 头部尚未处理完时暂存的字节（含请求体）。
  final List<int> _pending = <int>[];

  /// 头解析完成后的透传目的地。
  Socket? _sink;

  /// 请求头（含末尾 \r\n\r\n）是否已收齐。
  final Completer<void> headerCompleter = Completer<void>();

  bool _closed = false;
  bool _headerDone = false;

  Future<void> handle() async {
    _clientSub = client.listen(
      _onClientData,
      onError: (Object e) {
        _fail(e);
      },
      onDone: () {
        _finish();
      },
    );
    try {
      await headerCompleter.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          client.destroy();
          throw TimeoutException('读取请求头超时');
        },
      );
    } catch (e) {
      return;
    }
    try {
      final headerEnd = _findHeaderEnd(_pending);
      final headerBytes =
          headerEnd >= 0 ? _pending.sublist(0, headerEnd + 4) : _pending;
      final rest =
          headerEnd >= 0 ? _pending.sublist(headerEnd + 4) : const <int>[];
      _pending.clear();
      final header = utf8.decode(headerBytes, allowMalformed: true);
      final lines = const LineSplitter().convert(header);
      if (lines.isEmpty) {
        client.destroy();
        return;
      }
      final requestLine = lines[0].split(' ');
      if (requestLine.length < 3) {
        client.destroy();
        return;
      }
      final method = requestLine[0];
      final target = requestLine[1];
      if (method == 'CONNECT') {
        await _handleConnect(target, rest);
      } else {
        await _handlePlain(method, target, lines, rest);
      }
    } catch (e) {
      proxy._log('连接处理失败: $e');
      _fail(e);
    }
  }

  void _onClientData(List<int> data) {
    if (_closed) return;
    final sink = _sink;
    if (sink != null) {
      sink.add(data);
    } else {
      _pending.addAll(data);
      if (!_headerDone && _findHeaderEnd(_pending) >= 0) {
        _headerDone = true;
        if (!headerCompleter.isCompleted) headerCompleter.complete();
      }
    }
  }

  void _fail(Object e) {
    _closed = true;
    client.destroy();
    _sink?.destroy();
  }

  void _finish() {
    // client 关闭：半关闭透传目的地，让对端感知 EOF。
    _closed = true;
    try {
      _sink?.close();
    } catch (_) {}
    client.destroy();
  }

  int _findHeaderEnd(List<int> bytes) {
    for (var i = 0; i + 3 < bytes.length; i++) {
      if (bytes[i] == 13 &&
          bytes[i + 1] == 10 &&
          bytes[i + 2] == 13 &&
          bytes[i + 3] == 10) {
        return i;
      }
    }
    return -1;
  }

  /// CONNECT host:port → TCP 盲隧道。
  Future<void> _handleConnect(String target, List<int> rest) async {
    final parts = target.split(':');
    final host = parts[0];
    final p = parts.length > 1 ? int.tryParse(parts[1]) ?? 443 : 443;
    Socket? remote;
    try {
      remote = await Socket.connect(
        host,
        p,
        timeout: const Duration(seconds: 20),
      );
      client.write('HTTP/1.1 200 Connection Established\r\n\r\n');
      await client.flush();
      _sink = remote;
      if (rest.isNotEmpty) remote.add(rest);
      // remote → client：client 流已被本类占用，只能用 listen 转发
      remote.listen(
        client.add,
        onError: (Object e) {
          client.destroy();
          remote?.destroy();
        },
        onDone: () {
          try {
            client.flush().then((_) => client.destroy());
          } catch (_) {}
        },
      );
      await remote.done;
    } catch (e) {
      proxy._log('CONNECT 隧道失败 $target: $e');
      try {
        client.write('HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n');
        await client.flush();
      } catch (_) {}
      remote?.destroy();
      client.destroy();
    }
  }

  /// 明文 HTTP 请求（绝对 URI 形式）。
  Future<void> _handlePlain(
    String method,
    String target,
    List<String> headerLines,
    List<int> rest,
  ) async {
    final uri = Uri.tryParse(target);
    if (uri == null || !uri.hasAuthority) {
      _writeSimple(400, 'Bad Request');
      return;
    }

    // 命中捕获目标（只认真正的授权回调路径，忽略 favicon 等资源请求）
    if (uri.host == 'tgk-wcaime.wahlap.com' &&
        uri.path.contains('/wc_auth/oauth/callback/') &&
        !proxy._captured) {
      proxy._captured = true;
      proxy._log('捕获到授权链接');
      proxy.onAuthCaptured(target);
      final body = utf8.encode(CaptureProxy.redirectBody);
      final head = 'HTTP/1.1 202 Accepted\r\n'
          'Content-Type: text/html; charset=utf-8\r\n'
          'Content-Length: ${body.length}\r\n'
          'Connection: close\r\n'
          '\r\n';
      client.add(utf8.encode(head));
      client.add(body);
      await client.flush();
      client.destroy();
      return;
    }

    // 其余：转发到真实服务器
    Socket? remote;
    try {
      final port = uri.port == 0 ? 80 : uri.port;
      remote = await Socket.connect(
        uri.host,
        port,
        timeout: const Duration(seconds: 20),
      );
      // 重写请求行：绝对 URI → 相对路径；补 Host 头
      final path = (uri.path.isEmpty ? '/' : uri.path) +
          (uri.hasQuery ? '?${uri.query}' : '');
      final out = StringBuffer('$method $path HTTP/1.1\r\n');
      var hasHost = false;
      for (final line in headerLines.skip(1)) {
        if (line.isEmpty) continue;
        final lower = line.toLowerCase();
        if (lower.startsWith('host:')) {
          hasHost = true;
          out.writeln('Host: ${uri.host}');
          continue;
        }
        if (lower.startsWith('proxy-connection:')) {
          out.writeln('Connection: close');
          continue;
        }
        out.writeln(line);
      }
      if (!hasHost) out.writeln('Host: ${uri.host}');
      out.writeln();
      remote.add(utf8.encode(out.toString()));
      if (rest.isNotEmpty) remote.add(rest);
      // 后续 client 字节（请求体）直接透传给 remote
      _sink = remote;
      // remote → client
      remote.listen(
        client.add,
        onError: (Object e) {
          client.destroy();
          remote?.destroy();
        },
        onDone: () {
          try {
            client.flush().then((_) => client.destroy());
          } catch (_) {}
        },
      );
      await remote.done;
    } catch (e) {
      proxy._log('转发失败 $target: $e');
      _writeSimple(502, 'Bad Gateway');
      remote?.destroy();
    }
  }

  void _writeSimple(int status, String reason) {
    final body = utf8.encode(reason);
    client.add(utf8.encode(
      'HTTP/1.1 $status $reason\r\n'
      'Content-Length: ${body.length}\r\n'
      'Connection: close\r\n\r\n',
    ));
    client.add(body);
    client.destroy();
  }
}
