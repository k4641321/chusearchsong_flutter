package com.example.wahlap_proxy.vpn.core;

import android.content.Context;
import android.net.ConnectivityManager;
import android.net.LinkProperties;
import android.net.VpnService;
import android.util.Log;

import java.io.IOException;
import java.net.DatagramPacket;
import java.net.DatagramSocket;
import java.net.InetAddress;
import java.net.SocketTimeoutException;
import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 真实 DNS 解析器。
 *
 * VPN 启动后所有应用的 DNS（包括本进程内隧道构造 InetSocketAddress(host, port) 时的
 * 隐式解析）都会被自己的 DnsProxy 劫持成假 IP。隧道 socket 虽然 protect() 了，但
 * 解析发生在 connect 之前、走系统解析器（经 VPN）→ 拿到假 IP → protect 后的 socket
 * 直连假 IP（物理网络上不可达）→ 黑洞。
 *
 * 本类在 VPN establish 之前记录物理网络的原始 DNS 服务器，之后用 protect 过的
 * DatagramSocket 手工发 A 查询，绕过 VPN 拿到真实 IP，供隧道构造目标地址用。
 */
public final class RealDnsResolver {

    private static final ConcurrentHashMap<String, InetAddress> sCache = new ConcurrentHashMap<>();
    private static volatile List<InetAddress> sOriginalDnsServers = new ArrayList<>();
    private static volatile boolean sCaptured = false;

    private RealDnsResolver() {
    }

    /** 在 establishVPN() 之前调用：记录当前物理网络（Wi-Fi/数据）的 DNS 服务器。 */
    public static void captureOriginalDns(Context context) {
        try {
            ConnectivityManager cm = (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
            if (cm == null) {
                return;
            }
            LinkProperties lp = cm.getLinkProperties(cm.getActiveNetwork());
            if (lp == null || lp.getDnsServers() == null || lp.getDnsServers().isEmpty()) {
                return;
            }
            List<InetAddress> servers = new ArrayList<>();
            for (InetAddress dns : lp.getDnsServers()) {
                if (dns != null && !dns.isLoopbackAddress()) {
                    servers.add(dns);
                }
            }
            if (!servers.isEmpty()) {
                sOriginalDnsServers = servers;
            }
            sCaptured = true;
        } catch (Exception e) {
            Log.e(ProxyConfig.TAG, "captureOriginalDns failed", e);
        }
    }

    /** 用 protect 过的 socket 向原始 DNS 服务器发 A 查询，返回真实 IP；失败返回 null。 */
    public static InetAddress resolve(String host, VpnService vpnService) {
        if (host == null || host.isEmpty()) {
            return null;
        }
        InetAddress cached = sCache.get(host);
        if (cached != null) {
            return cached;
        }
        if (!sCaptured) {
            // 没捕获到原始 DNS 时退回系统解析（可能在 VPN 启动前调用，结果正确）
            try {
                return InetAddress.getByName(host);
            } catch (Exception e) {
                return null;
            }
        }
        for (InetAddress server : sOriginalDnsServers) {
            InetAddress result = queryServer(host, server, vpnService);
            if (result != null) {
                sCache.put(host, result);
                return result;
            }
        }
        return null;
    }

    private static InetAddress queryServer(String host, InetAddress server, VpnService vpnService) {
        DatagramSocket socket = null;
        try {
            socket = new DatagramSocket();
            socket.setSoTimeout(2000);
            if (vpnService != null && !vpnService.protect(socket)) {
                return null;
            }

            // 构造最小 DNS A 查询
            ByteBuffer query = ByteBuffer.allocate(512);
            int transactionId = (int) (System.currentTimeMillis() & 0xFFFF);
            query.putShort((short) transactionId);
            query.putShort((short) 0x0100); // RD=1
            query.putShort((short) 1);      // QDCOUNT
            query.putShort((short) 0);      // ANCOUNT
            query.putShort((short) 0);      // NSCOUNT
            query.putShort((short) 0);      // ARCOUNT
            for (String label : host.split("\\.")) {
                byte[] bytes = label.getBytes("US-ASCII");
                query.put((byte) bytes.length);
                query.put(bytes);
            }
            query.put((byte) 0);
            query.putShort((short) 1);      // TYPE=A
            query.putShort((short) 1);      // CLASS=IN

            byte[] data = new byte[query.position()];
            query.flip();
            query.get(data);
            socket.send(new DatagramPacket(data, data.length, server, 53));

            byte[] buf = new byte[1024];
            DatagramPacket response = new DatagramPacket(buf, buf.length);
            socket.receive(response);
            return parseARecord(buf, response.getLength(), transactionId);
        } catch (SocketTimeoutException e) {
            return null;
        } catch (IOException | RuntimeException e) {
            return null;
        } finally {
            if (socket != null) {
                socket.close();
            }
        }
    }

    /** 解析 DNS 应答里的第一条 A 记录。 */
    private static InetAddress parseARecord(byte[] data, int length, int expectedId) {
        try {
            ByteBuffer buf = ByteBuffer.wrap(data, 0, length);
            int id = buf.getShort() & 0xFFFF;
            if (id != expectedId) {
                return null;
            }
            int flags = buf.getShort() & 0xFFFF;
            if ((flags & 0x000F) != 0) { // RCODE != NOERROR
                return null;
            }
            int qdcount = buf.getShort() & 0xFFFF;
            int ancount = buf.getShort() & 0xFFFF;
            buf.getShort(); // NSCOUNT
            buf.getShort(); // ARCOUNT

            // 跳过 Question
            for (int i = 0; i < qdcount; i++) {
                while (true) {
                    int len = buf.get() & 0xFF;
                    if (len == 0) {
                        break;
                    }
                    if ((len & 0xC0) == 0xC0) { // compression pointer
                        buf.get();
                        break;
                    }
                    buf.position(buf.position() + len);
                }
                buf.getShort(); // QTYPE
                buf.getShort(); // QCLASS
            }

            // 读 Answer
            for (int i = 0; i < ancount; i++) {
                while (true) {
                    int len = buf.get() & 0xFF;
                    if (len == 0) {
                        break;
                    }
                    if ((len & 0xC0) == 0xC0) {
                        buf.get();
                        break;
                    }
                    buf.position(buf.position() + len);
                }
                int type = buf.getShort() & 0xFFFF;
                buf.getShort(); // CLASS
                buf.getInt();   // TTL
                int rdlength = buf.getShort() & 0xFFFF;
                if (type == 1 && rdlength == 4) {
                    byte[] addr = new byte[4];
                    buf.get(addr);
                    return InetAddress.getByAddress(addr);
                }
                buf.position(buf.position() + rdlength);
            }
            return null;
        } catch (Exception e) {
            return null;
        }
    }
}
