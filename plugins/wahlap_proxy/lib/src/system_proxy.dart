import 'dart:convert';
import 'dart:io';

/// 系统代理设置：把操作系统的 HTTP 代理指向本地捕获代理。
///
/// - Windows: 注册表 Internet Settings + InternetSetOption 广播（wininet）
/// - macOS: networksetup -setwebproxy（对常见网络服务）
/// - Linux: gsettings (GNOME)
///
/// 异常退出（崩溃/强杀进程）容错：
/// - [enable] 先备份用户原有设置（Windows 同时备份 ProxyEnable 与 ProxyServer），
///   [disable] 完整还原；
/// - 备份文件同时充当“劫持中”标记：进程被强杀而来不及还原时，下次
///   [recoverIfNeeded]（或 [enable]）会先检测残留并自动还原；
/// - 死端口启发式：劫持时若原值是启用的本地 127.0.0.1 代理但其端口无人监听，
///   视为残留的死配置，按“无代理”备份而不还原它。
class SystemProxy {
  const SystemProxy._();

  /// Windows 备份文件（内容为 "原ProxyEnable\n原ProxyServer"）。
  static const _backupFile = 'wahlap_proxy_proxy_backup';

  /// macOS/Linux 劫持标记文件。
  static const _markerFile = 'wahlap_proxy_proxy_active';

  /// 是否支持当前平台。
  static bool get isSupported =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  static String _tmpPath(String name) {
    final tmp = Directory.systemTemp.path;
    return Platform.isWindows ? '$tmp\\$name' : '$tmp/$name';
  }

  /// wininet 广播，让设置立即生效。
  static const _winBroadcast = r'''
$sig = '[DllImport("wininet.dll", SetLastError=true)] public static extern bool InternetSetOption(IntPtr hInternet, int dwOption, IntPtr lpBuffer, int dwBufferLength);'
$t = Add-Type -MemberDefinition $sig -Name WinInet -Namespace Native -PassThru
$t::InternetSetOption([IntPtr]::Zero, 39, [IntPtr]::Zero, 0) | Out-Null
$t::InternetSetOption([IntPtr]::Zero, 95, [IntPtr]::Zero, 0) | Out-Null
''';

  /// Windows 还原脚本：从备份恢复原设置并删除备份。
  ///
  /// - 新格式（两行：flag + server）完整还原 ProxyEnable 与 ProxyServer；
  /// - 旧格式（一行，仅 server）只还原 server、不动 ProxyEnable（原值未知，
  ///   贸然改动可能关掉正在使用的代理）；
  /// - 无备份时仅置 ProxyEnable=0（当前值指向我们的死端口，必须关闭）。
  static String _winRestoreScript() => '''
\$reg = 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings'
\$backup = Join-Path \$env:TEMP '$_backupFile'
if (Test-Path \$backup) {
  \$lines = @(Get-Content \$backup)
  \$srv = ''
  \$flag = \$null
  if (\$lines.Count -ge 2) {
    \$flag = "\$(\$lines[0])".Trim()
    \$srv = "\$(\$lines[1])".Trim()
  } elseif (\$lines.Count -eq 1) {
    \$srv = "\$(\$lines[0])".Trim()
  }
  if (\$srv) { Set-ItemProperty -Path \$reg -Name ProxyServer -Value \$srv }
  if (\$flag -eq '0' -or \$flag -eq '1') {
    Set-ItemProperty -Path \$reg -Name ProxyEnable -Value ([int]\$flag)
  }
  Remove-Item \$backup -Force -ErrorAction SilentlyContinue
} else {
  Set-ItemProperty -Path \$reg -Name ProxyEnable -Value 0
}
$_winBroadcast
''';

  /// 设置系统 HTTP 代理为 127.0.0.1:[port]。
  static Future<void> enable(int port) async {
    if (Platform.isWindows) {
      final script = '''
\$reg = 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Internet Settings'
\$backup = Join-Path \$env:TEMP '$_backupFile'
if (Test-Path \$backup) {
  \$lines = @(Get-Content \$backup)
  \$srv = ''
  \$flag = \$null
  if (\$lines.Count -ge 2) {
    \$flag = "\$(\$lines[0])".Trim()
    \$srv = "\$(\$lines[1])".Trim()
  } elseif (\$lines.Count -eq 1) {
    \$srv = "\$(\$lines[0])".Trim()
  }
  if (\$srv) { Set-ItemProperty -Path \$reg -Name ProxyServer -Value \$srv }
  if (\$flag -eq '0' -or \$flag -eq '1') {
    Set-ItemProperty -Path \$reg -Name ProxyEnable -Value ([int]\$flag)
  }
  Remove-Item \$backup -Force -ErrorAction SilentlyContinue
}
\$cur = Get-ItemProperty -Path \$reg -ErrorAction SilentlyContinue
\$oldServer = ''
\$oldEnable = 0
if (\$cur) {
  if (\$cur.ProxyServer) { \$oldServer = "\$(\$cur.ProxyServer)" }
  if (\$null -ne \$cur.ProxyEnable) { \$oldEnable = [int]\$cur.ProxyEnable }
}
if (-not \$oldServer) {
  \$oldEnable = 0
} elseif (\$oldEnable -eq 1 -and \$oldServer -like '127.0.0.1:*') {
  \$sp = 0
  if ([int]::TryParse((\$oldServer -split ':')[-1], [ref]\$sp)) {
    \$alive = [bool](Get-NetTCPConnection -LocalPort \$sp -State Listen -ErrorAction SilentlyContinue)
    if (-not \$alive) { \$oldServer = ''; \$oldEnable = 0 }
  }
}
Set-Content -Path \$backup -Value ((@(\$oldEnable, \$oldServer)) -join [char]10)
Set-ItemProperty -Path \$reg -Name ProxyServer -Value '127.0.0.1:$port'
Set-ItemProperty -Path \$reg -Name ProxyEnable -Value 1
$_winBroadcast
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
      _writeMarker();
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
      _writeMarker();
    }
  }

  /// 恢复系统代理（取消劫持）。
  static Future<void> disable() async {
    if (Platform.isWindows) {
      await _ps(_winRestoreScript());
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
    _deleteMarker();
  }

  /// 进程被强杀（任务管理器结束进程/崩溃）来不及还原时，恢复残留的系统代理设置。
  ///
  /// 返回是否执行了恢复；无残留（或平台不支持）时返回 false。
  /// 建议在应用启动时调用一次（[startProxy] 前也会自动调用）。
  static Future<bool> recoverIfNeeded() async {
    if (Platform.isWindows) {
      final backup = File(_tmpPath(_backupFile));
      if (!backup.existsSync()) return false;
      await _ps(_winRestoreScript());
      return true;
    }
    if (Platform.isMacOS || Platform.isLinux) {
      final marker = File(_tmpPath(_markerFile));
      if (!marker.existsSync()) return false;
      await disable();
      return true;
    }
    return false;
  }

  static void _writeMarker() {
    try {
      File(_tmpPath(_markerFile)).writeAsStringSync('active');
    } catch (_) {}
  }

  static void _deleteMarker() {
    try {
      final marker = File(_tmpPath(_markerFile));
      if (marker.existsSync()) marker.deleteSync();
    } catch (_) {}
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
