package com.example.wahlap_proxy.vpn.core;

import android.app.PendingIntent;
import android.content.Intent;
import android.net.VpnService;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.ParcelFileDescriptor;
import android.util.Log;

import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.ConcurrentHashMap;

import com.example.wahlap_proxy.R;
import com.example.wahlap_proxy.vpn.dns.DnsPacket;
import com.example.wahlap_proxy.vpn.tcpip.CommonMethods;
import com.example.wahlap_proxy.vpn.tcpip.IPHeader;
import com.example.wahlap_proxy.vpn.tcpip.TCPHeader;
import com.example.wahlap_proxy.vpn.tcpip.UDPHeader;

/**
 * Ported from MaiproberPlus LocalVpnService.
 *
 * Differences from the original:
 *  - The original waitUntilPreapared() busy-loop is replaced by the modern
 *    flow: the app calls VpnService.prepare() through the Flutter plugin
 *    and only starts this service once permission is granted.
 *  - Resources are read from the plugin's own R class.
 */
public class LocalVpnService extends VpnService implements Runnable {
    public static final String ACTION_DISCONNECT = "com.example.wahlap_proxy.vpn.DISCONNECT";

    public static volatile LocalVpnService Instance;
    public static volatile boolean IsRunning = false;

    private static final ConcurrentHashMap<onStatusChangedListener, Object> m_OnStatusChangedListeners = new ConcurrentHashMap<>();

    private Thread m_VPNThread;
    private ParcelFileDescriptor m_VPNInterface;
    private TcpProxyServer m_TcpProxyServer;
    private DnsProxy m_DnsProxy;
    private FileOutputStream m_VPNOutputStream;

    private final byte[] m_Packet;
    private final IPHeader m_IPHeader;
    private final TCPHeader m_TCPHeader;
    private final UDPHeader m_UDPHeader;
    private final ByteBuffer m_DNSBuffer;
    private final Handler m_Handler;
    private long m_SentBytes;
    private long m_ReceivedBytes;
    private int LOCAL_IP;

    public LocalVpnService() {
        m_Handler = Handler.createAsync(Looper.getMainLooper());
        m_Packet = new byte[20000];
        m_IPHeader = new IPHeader(m_Packet, 0);
        m_TCPHeader = new TCPHeader(m_Packet, 20);
        m_UDPHeader = new UDPHeader(m_Packet, 20);
        m_DNSBuffer = ((ByteBuffer) ByteBuffer.wrap(m_Packet).position(28)).slice();
        Instance = this;
    }

    public static void addOnStatusChangedListener(onStatusChangedListener listener) {
        if (!m_OnStatusChangedListeners.containsKey(listener)) {
            m_OnStatusChangedListeners.put(listener, 1);
        }
    }

    public static void removeOnStatusChangedListener(onStatusChangedListener listener) {
        m_OnStatusChangedListeners.remove(listener);
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && Objects.equals(intent.getAction(), ACTION_DISCONNECT)) {
            IsRunning = false;
            dispose();
            return START_NOT_STICKY;
        }

        IsRunning = true;
        try {
            // 若已有旧 VPN 线程在跑（重复启动），先让它退出并等待其清理完旧接口
            if (m_VPNThread != null) {
                IsRunning = false;
                try {
                    m_VPNThread.join(1500);
                } catch (InterruptedException ignored) {
                    Thread.currentThread().interrupt();
                }
                IsRunning = true;
            }
            stopLocalServers();
            m_TcpProxyServer = new TcpProxyServer(0);
            m_TcpProxyServer.start();
            writeLog("LocalTcpServer started.");

            m_DnsProxy = new DnsProxy();
            m_DnsProxy.start();
        } catch (IOException e) {
            writeLog("Fatal error: %s", e.toString());
            dispose();
            return START_NOT_STICKY;
        }
        m_VPNThread = new Thread(this, "VPNServiceThread");
        m_VPNThread.start();
        return START_NOT_STICKY;
    }

    @Override
    public IBinder onBind(Intent intent) {
        String action = intent.getAction();
        if (VpnService.SERVICE_INTERFACE.equals(action)) {
            return super.onBind(intent);
        }
        return null;
    }

    private void onStatusChanged(final String status, final boolean isRunning) {
        m_Handler.post(() -> {
            for (Map.Entry<onStatusChangedListener, Object> entry : m_OnStatusChangedListeners.entrySet()) {
                entry.getKey().onStatusChanged(status, isRunning);
            }
        });
    }

    public void writeLog(final String format, Object... args) {
        final String logString = String.format(format, args);
        m_Handler.post(() -> {
            for (Map.Entry<onStatusChangedListener, Object> entry : m_OnStatusChangedListeners.entrySet()) {
                entry.getKey().onLogReceived(logString);
            }
        });
    }

    public void sendUDPPacket(IPHeader ipHeader, UDPHeader udpHeader) {
        try {
            CommonMethods.ComputeUDPChecksum(ipHeader, udpHeader);
            this.m_VPNOutputStream.write(ipHeader.m_Data, ipHeader.m_Offset, ipHeader.getTotalLength());
        } catch (IOException ignored) {
        }
    }

    @Override
    public synchronized void run() {
        try {
            writeLog("Android version: %s", Build.VERSION.RELEASE);
            runVPN();
        } catch (InterruptedException e) {
            Log.e(ProxyConfig.TAG, "Exception", e);
        } catch (Exception e) {
            writeLog("Fatal error: %s", e.toString());
        }

        writeLog("VpnProxy terminated.");
        // 只有当前活跃的 VPN 线程才有权清理，避免旧线程退出时误杀新会话
        if (Thread.currentThread() == m_VPNThread) {
            dispose();
        }
    }

    private void runVPN() throws Exception {
        // 在 VPN 建立前记录物理网络的原始 DNS：隧道后续解析域名时需绕过自己的劫持
        RealDnsResolver.captureOriginalDns(this);
        this.m_VPNInterface = establishVPN();
        this.m_VPNOutputStream = new FileOutputStream(m_VPNInterface.getFileDescriptor());
        try (FileInputStream in = new FileInputStream(m_VPNInterface.getFileDescriptor())) {
            while (IsRunning) {
                boolean idle = true;
                int size;
                try {
                    size = in.read(m_Packet);
                } catch (IOException ex) {
                    // tun 接口被新的 establish() 撤销或服务停止时，read 会抛异常；静默退出
                    break;
                }
                if (size > 0) {
                    if (m_DnsProxy == null || m_TcpProxyServer == null || m_DnsProxy.Stopped || m_TcpProxyServer.Stopped) {
                        in.close();
                        throw new Exception("LocalServer stopped.");
                    }
                    try {
                        onIPPacketReceived(m_IPHeader, size);
                        idle = false;
                    } catch (IOException ex) {
                        Log.e(ProxyConfig.TAG, "IOException when processing IP packet", ex);
                    }
                }
                if (idle) {
                    Thread.sleep(100);
                    NatSessionManager.clearExpiredSessions();
                }
            }
        }
    }

    void onIPPacketReceived(IPHeader ipHeader, int size) throws IOException {
        switch (ipHeader.getProtocol()) {
            case IPHeader.TCP: {
                TCPHeader tcpHeader = m_TCPHeader;
                tcpHeader.m_Offset = ipHeader.getHeaderLength();
                if (ipHeader.getSourceIP() == LOCAL_IP) {
                    if (tcpHeader.getSourcePort() == m_TcpProxyServer.Port) {
                        NatSession session = NatSessionManager.getSession(tcpHeader.getDestinationPort());
                        if (session != null) {
                            ipHeader.setSourceIP(ipHeader.getDestinationIP());
                            tcpHeader.setSourcePort(session.RemotePort);
                            ipHeader.setDestinationIP(LOCAL_IP);

                            CommonMethods.ComputeTCPChecksum(ipHeader, tcpHeader);
                            m_VPNOutputStream.write(ipHeader.m_Data, ipHeader.m_Offset, size);
                            m_ReceivedBytes += size;
                        }
                    } else {
                        int portKey = tcpHeader.getSourcePort();
                        NatSession session = NatSessionManager.getSession(portKey);
                        if (session == null || session.RemoteIP != ipHeader.getDestinationIP() || session.RemotePort != tcpHeader.getDestinationPort()) {
                            session = NatSessionManager.createSession(portKey, ipHeader.getDestinationIP(), tcpHeader.getDestinationPort());
                        }

                        session.LastNanoTime = System.nanoTime();
                        session.PacketSent++;

                        int tcpDataSize = ipHeader.getDataLength() - tcpHeader.getHeaderLength();

                        if (session.PacketSent == 2 && tcpDataSize == 0) {
                            return;
                        }

                        if (session.BytesSent == 0 && tcpDataSize > 10) {
                            int dataOffset = tcpHeader.m_Offset + tcpHeader.getHeaderLength();
                            String host = HttpHostHeaderParser.parseHost(tcpHeader.m_Data, dataOffset, tcpDataSize);
                            if (host != null) {
                                session.RemoteHost = host;
                            }
                        }

                        ipHeader.setSourceIP(ipHeader.getDestinationIP());
                        ipHeader.setDestinationIP(LOCAL_IP);
                        tcpHeader.setDestinationPort((short) m_TcpProxyServer.Port);

                        CommonMethods.ComputeTCPChecksum(ipHeader, tcpHeader);
                        m_VPNOutputStream.write(ipHeader.m_Data, ipHeader.m_Offset, size);
                        session.BytesSent += tcpDataSize;
                        m_SentBytes += size;
                    }
                }
                break;
            }
            case IPHeader.UDP: {
                UDPHeader udpHeader = m_UDPHeader;
                udpHeader.m_Offset = ipHeader.getHeaderLength();
                if (ipHeader.getSourceIP() == LOCAL_IP && udpHeader.getDestinationPort() == 53) {
                    m_DNSBuffer.clear();
                    m_DNSBuffer.limit(ipHeader.getDataLength() - 8);
                    DnsPacket dnsPacket = DnsPacket.FromBytes(m_DNSBuffer);
                    if (dnsPacket != null && dnsPacket.Header.QuestionCount > 0) {
                        m_DnsProxy.onDnsRequestReceived(ipHeader, udpHeader, dnsPacket);
                    }
                }
                break;
            }
        }
    }

    private ParcelFileDescriptor establishVPN() {
        NatSessionManager.clearAllSessions();

        Builder builder = new Builder();
        builder.setMtu(ProxyConfig.Instance.getMTU());

        ProxyConfig.IPAddress ipAddress = ProxyConfig.Instance.getDefaultLocalIP();
        LOCAL_IP = CommonMethods.ipStringToInt(ipAddress.Address);
        builder.addAddress(ipAddress.Address, ipAddress.PrefixLength);

        for (String routeAddress : getResources().getStringArray(R.array.bypass_private_route)) {
            String[] addr = routeAddress.split("/");
            builder.addRoute(addr[0], Integer.parseInt(addr[1]));
        }

        builder.addRoute(CommonMethods.ipIntToString(ProxyConfig.FAKE_NETWORK_IP), 16);

        // 强制把所有应用的 DNS 指到 VPN 内的假 DNS（26.25.0.53）。
        // 手机 Wi-Fi 的 DNS 常是私网路由器（192.168.x.x），这类查询会绕过 VPN 路由表，
        // DnsProxy 收不到 → 假域名（chunithm.hook 等）无法劫持。把 DNS 服务器设到
        // 已 addRoute 的假网段内，DNS 查询必然进 tun，由 UDP:53 分支统一劫持应答。
        builder.addDnsServer(CommonMethods.ipIntToString(ProxyConfig.FAKE_NETWORK_IP | 0x00000053));

        Intent intent = getPackageManager().getLaunchIntentForPackage(getPackageName());
        if (intent != null) {
            PendingIntent pendingIntent = PendingIntent.getActivity(this, 0, intent, PendingIntent.FLAG_IMMUTABLE);
            builder.setConfigureIntent(pendingIntent);
        }

        builder.setSession(ProxyConfig.Instance.getSessionName());

        ParcelFileDescriptor pfdDescriptor = builder.establish();
        onStatusChanged(ProxyConfig.Instance.getSessionName() + " " + getString(R.string.vpn_connected_status), true);
        return pfdDescriptor;
    }

    private void stopLocalServers() {
        try {
            if (m_TcpProxyServer != null) {
                m_TcpProxyServer.stop();
                m_TcpProxyServer = null;
            }
        } catch (Exception ignored) {
        }
        try {
            if (m_DnsProxy != null) {
                m_DnsProxy.stop();
                m_DnsProxy = null;
            }
        } catch (Exception ignored) {
        }
    }

    private synchronized void dispose() {
        onStatusChanged(ProxyConfig.Instance.getSessionName() + " " + getString(R.string.vpn_disconnected_status), false);

        IsRunning = false;

        try {
            if (m_VPNInterface != null) {
                m_VPNInterface.close();
                m_VPNInterface = null;
            }
        } catch (Exception e) {
            // ignore
        }

        try {
            if (m_VPNOutputStream != null) {
                m_VPNOutputStream.close();
                m_VPNOutputStream = null;
            }
        } catch (Exception ignored) {
        }

        if (m_VPNThread != null) {
            m_VPNThread.interrupt();
            m_VPNThread = null;
        }

        stopLocalServers();
    }

    @Override
    public void onDestroy() {
        if (IsRunning) dispose();
        try {
            if (m_TcpProxyServer != null) {
                m_TcpProxyServer.stop();
                m_TcpProxyServer = null;
            }
        } catch (Exception ignored) {
        }

        try {
            if (m_DnsProxy != null) {
                m_DnsProxy.stop();
                m_DnsProxy = null;
            }
        } catch (Exception ignored) {
        }
        super.onDestroy();
    }

    public interface onStatusChangedListener {
        void onStatusChanged(String status, Boolean isRunning);
        void onLogReceived(String logString);
    }
}
