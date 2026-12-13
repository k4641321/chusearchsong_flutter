import 'dart:convert';
import 'dart:io';

/// 系统代理设置：把操作系统的 HTTP 代理指向本地捕获代理。
///
/// - Windows: 注册表 Internet Settings + InternetSetOption 广播（wininet）
/// - macOS: networksetup -setwebproxy（对常见网络服务）
/// - Linux: gsettings (GNOME)
class SystemProxy {
  const SystemProxy._();

  static const _backupFile = 'wahlap_proxy_proxy_backup';

  /// 是否支持当前平台。
  static bool get isSupported =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  /// 设置系统 HTTP 代理为 127.0.0.1:[port]。
  static Future<void> enable(int port) async {
    if (Platform.isWindows) {
      final script = '''
\$reg = 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings'
\$backup = Join-Path \$env:TEMP '$_backupFile'
if (-not (Test-Path \$backup)) {
  \$old = Get-ItemProperty -Path \$reg -ErrorAction SilentlyContinue
  if (\$old -and \$old.ProxyServer) {
    Set-Content -Path \$backup -Value \$old.ProxyServer
  }
}
Set-ItemProperty -Path \$reg -Name ProxyServer -Value '127.0.0.1:$port'
Set-ItemProperty -Path \$reg -Name ProxyEnable -Value 1
\$sig = '[DllImport("wininet.dll", SetLastError=true)] public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int dwBufferLength);'
\$t = Add-Type -MemberDefinition \$sig -Name WinInet -Namespace Native -PassThru
\$t::InternetSetOption([IntPtr]::Zero, 39, [IntPtr]::Zero, 0) | Out-Null
\$t::InternetSetOption([IntPtr]::Zero, 95, [IntPtr]::Zero, 0) | Out-Null
''';
      await _ps(script);
    } else if (Platform.isMacOS) {
      final services = await _macServices();
      for (final s in services) {
        await _run('networksetup', [
          '-setwebproxy',
          s,
          '127.0.0.1',
          '$port',
        ], canFail: true);
        await _run('networksetup', [
          '-setwebproxystate',
          s,
          'on',
        ], canFail: true);
      }
    } else if (Platform.isLinux) {
      final r = await _run('gsettings', [
        'get',
        'org.gnome.system.proxy',
        'mode',
      ], canFail: true);
      if (r != null) {
        await _run('gsettings', [
          'set',
          'org.gnome.system.proxy.http',
          'host',
          '127.0.0.1',
        ], canFail: true);
        await _run('gsettings', [
          'set',
          'org.gnome.system.proxy.http',
          'port',
          '$port',
        ], canFail: true);
        await _run('gsettings', [
          'set',
          'org.gnome.system.proxy',
          'mode',
          'manual',
        ], canFail: true);
      }
    }
  }

  /// 恢复系统代理（取消劫持）。
  static Future<void> disable() async {
    if (Platform.isWindows) {
      final script = '''
\$reg = 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings'
\$backup = Join-Path \$env:TEMP '$_backupFile'
if (Test-Path \$backup) {
  \$old = (Get-Content \$backup).Trim()
  if (\$old) {
    Set-ItemProperty -Path \$reg -Name ProxyServer -Value \$old
  }
  Remove-Item \$backup -ErrorAction SilentlyContinue
}
Set-ItemProperty -Path \$reg -Name ProxyEnable -Value 0
\$sig = '[DllImport("wininet.dll", SetLastError=true)] public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int dwBufferLength);'
\$t = Add-Type -MemberDefinition \$sig -Name WinInet -Namespace Native -PassThru
\$t::InternetSetOption([IntPtr]::Zero, 39, [IntPtr]::Zero, 0) | Out-Null
\$t::InternetSetOption([IntPtr]::Zero, 95, [IntPtr]::Zero, 0) | Out-Null
''';
      await _ps(script);
    } else if (Platform.isMacOS) {
      final services = await _macServices();
      for (final s in services) {
        await _run('networksetup', [
          '-setwebproxystate',
          s,
          'off',
        ], canFail: true);
      }
    } else if (Platform.isLinux) {
      await _run('gsettings', [
        'set',
        'org.gnome.system.proxy',
        'mode',
        'none',
      ], canFail: true);
    }
  }

  /// macOS 上获取所有已连接的网络服务名。
  static Future<List<String>> _macServices() async {
    final r = await _run('networksetup', ['-listallnetworkservices'], canFail: true);
    if (r == null) return ['Wi-Fi'];
    final services = <String>[];
    for (final line in const LineSplitter().convert(r).skip(1)) {
      final s = line.trim();
      if (s.isNotEmpty && !s.startsWith('*')) services.add(s);
    }
    return services.isEmpty ? ['Wi-Fi'] : services;
  }

  static Future<void> _ps(String script) async {
    final file = File(
      Directory.systemTemp.createTempSync().path + r'\proxy.ps1',
    );
    file.writeAsStringSync(script, flush: true);
    try {
      final p = await Process.run('powershell', [
        '-NoProfile',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        file.path,
      ]);
      if (p.exitCode != 0) {
        throw SystemProxyException(
          'PowerShell 设置代理失败: ${(p.stderr as String).trim()}',
        );
      }
    } finally {
      file.deleteSync();
    }
  }

  static Future<String?> _run(
    String cmd,
    List<String> args, {
    bool canFail = false,
  }) async {
    try {
      final p = await Process.run(cmd, args);
      final out = (p.stdout as String).trim();
      if (p.exitCode != 0 && !canFail) {
        throw SystemProxyException('命令失败 $cmd: ${p.stderr}');
      }
      return out.isEmpty ? null : out;
    } catch (e) {
      if (canFail) return null;
      throw SystemProxyException('无法执行 $cmd: $e');
    }
  }
}

class SystemProxyException implements Exception {
  SystemProxyException(this.message);
  final String message;
  @override
  String toString() => 'SystemProxyException: $message';
}
