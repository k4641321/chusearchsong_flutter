package com.example.wahlap_proxy.vpn.core;

import com.example.wahlap_proxy.core.proxy.HookRedirectServer;
import com.example.wahlap_proxy.core.proxy.HookServer;

import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.channels.Selector;

import com.example.wahlap_proxy.vpn.tunnel.HttpCapturerTunnel;
import com.example.wahlap_proxy.vpn.tunnel.RawTunnel;
import com.example.wahlap_proxy.vpn.tunnel.Tunnel;

public class TunnelFactory {

    /** 走假 DNS 劫持并转发到本地 HookServer 的域名（微信会拦截 127.0.0.1 链接） */
    public static final Set<String> HOOK_DOMAINS = new HashSet<>(Arrays.asList(
            "chunithm.hook", "hook.chunithm.local", "maimai.hook"));
    /**
     * wrap a channel accepted from the VPN local TCP proxy server.
     */
    public static Tunnel wrap(java.nio.channels.SocketChannel channel, Selector selector) throws IOException {
        return new RawTunnel(channel, selector);
    }

    /**
     * createTunnelByConfig: 拦截 wahlap.com 的 80 端口明文 HTTP 流量，
     * 转发给 HttpCapturerTunnel（连接本地 HttpRedirectServer 9457），
     * 在 beforeSend 中解析请求并捕获授权链接。
     */
    public static Tunnel createTunnelByConfig(InetSocketAddress destAddress, Selector selector) throws IOException {
        String host = destAddress.getHostName();
        // hook 域名：微信等 App 会拒绝 127.0.0.1 链接，但对普通域名放行；
        // 该域名的 DNS 已被本 VPN 劫持（所有域名均返回假 IP），因此这里把
        // 指向 hook 域名的连接转发到本机 HookServer。
        if (host != null && HOOK_DOMAINS.contains(host)) {
            InetSocketAddress hook = new InetSocketAddress("127.0.0.1", HookServer.Port);
            return new RawTunnel(hook, selector);
        }
        if (host != null && host.endsWith("wahlap.com") && destAddress.getPort() == 80) {
            InetSocketAddress redir = new InetSocketAddress("127.0.0.1", HookRedirectServer.Port);
            return new HttpCapturerTunnel(redir, selector);
        }
        if (destAddress.isUnresolved()) {
            // 不能用 new InetSocketAddress(host, port)：其构造时经系统解析器走本 VPN，
            // 会被自己的 DnsProxy 劫持成假 IP。用 protect 过的原始 DNS 解析真实 IP。
            InetAddress real = RealDnsResolver.resolve(host, LocalVpnService.Instance);
            if (real != null) {
                return new RawTunnel(new InetSocketAddress(real, destAddress.getPort()), selector);
            }
            return new RawTunnel(new InetSocketAddress(host, destAddress.getPort()), selector);
        }
        return new RawTunnel(destAddress, selector);
    }
}
