package com.example.wahlap_proxy.vpn.tunnel;

import com.example.wahlap_proxy.core.hook.InterceptHandler;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.ByteBuffer;
import java.nio.channels.Selector;

/**
 * Ported from MaiproberPlus HttpCapturerTunnel:
 * before sending data toward the hook server, parse the HTTP request
 * line + Host header into the full URL; if it belongs to
 * tgk-wcaime.wahlap.com, fire the auth-hook callback.
 */
public class HttpCapturerTunnel extends Tunnel {
    public HttpCapturerTunnel(InetSocketAddress serverAddress, Selector selector) throws IOException {
        super(serverAddress, selector);
    }

    @Override
    protected void beforeSend(ByteBuffer buffer) throws Exception {
        //  Copy on write.
        if (buffer.hasArray()) {
            String body = new String(buffer.array());
            if (!body.contains("HTTP")) return;
            String[] lines = body.split("\r\n");
            String url = getUrl(lines);
            // 只捕获真正的授权回调（redirect_uri 指回 /wc_auth/oauth/callback/...），
            // 忽略 favicon.ico 等资源请求，避免后续请求覆盖已捕获的授权链接。
            // 对应原版 InterceptHandler 里 target.contains("chunithm"/"maimai-dx") 的过滤。
            if (url.contains("tgk-wcaime.wahlap.com")
                    && url.contains("/wc_auth/oauth/callback/")) {
                InterceptHandler.onAuthHook(url);
            }
        }
    }

    @Override
    protected void afterReceived(ByteBuffer buffer) throws Exception {
    }

    @Override
    protected void onDispose() {
    }

    @Override
    protected void onConnected(ByteBuffer buffer) throws Exception {
        onTunnelEstablished();
    }

    @Override
    protected boolean isTunnelEstablished() {
        return true;
    }

    private String getUrl(String[] lines) {
        String path = lines[0].split(" ")[1];
        String host = "";
        for (String line : lines) {
            if (line.toLowerCase().startsWith("host")) {
                host = line.substring(line.indexOf(':')).replace(":", "").trim();
                // remove leading \n or \r
                host = host.replaceAll("^[\\n\\r ]+", "");
                break;
            }
        }
        return "http://" + host + path;
    }
}
