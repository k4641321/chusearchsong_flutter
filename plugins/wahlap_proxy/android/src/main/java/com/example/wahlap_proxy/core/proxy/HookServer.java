package com.example.wahlap_proxy.core.proxy;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.ServerSocket;
import java.net.Socket;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicBoolean;

import com.example.wahlap_proxy.core.hook.HookManager;
import com.example.wahlap_proxy.core.wahlap.WahlapClient;

/**
 * Ported from MaiproberPlus HttpServer (NanoHTTPD, port 8284), re-implemented
 * on a raw ServerSocket to avoid extra dependencies.
 *
 * Routes:
 *   /auth/maimai   -> 302 to getAuthUrl("maimai-dx")
 *   /auth/chunithm -> 302 to getAuthUrl("chunithm")
 *   /0             -> 302 to /auth/maimai?random=... (busts WeChat webview cache)
 *   /1             -> 302 to /auth/chunithm?random=...
 */
public class HookServer {
    public static final int Port = 8284;

    private ServerSocket m_ServerSocket;
    private final AtomicBoolean m_Running = new AtomicBoolean(false);
    private final ExecutorService m_Executor;

    public HookServer() {
        m_Executor = Executors.newCachedThreadPool();
    }

    public void start() throws IOException {
        if (m_Running.getAndSet(true)) return;
        m_ServerSocket = new ServerSocket(Port);
        Thread t = new Thread(() -> {
            while (m_Running.get()) {
                try {
                    Socket client = m_ServerSocket.accept();
                    m_Executor.execute(() -> handle(client));
                } catch (IOException e) {
                    if (m_Running.get()) {
                        // server socket closed unexpectedly
                    }
                }
            }
        }, "HookServerThread");
        t.setDaemon(true);
        t.start();
    }

    public void stop() {
        m_Running.set(false);
        try {
            if (m_ServerSocket != null) m_ServerSocket.close();
        } catch (IOException ignored) {
        }
        m_Executor.shutdownNow();
    }

    private void handle(Socket client) {
        try (Socket c = client) {
            c.setSoTimeout(15000);
            BufferedReader reader = new BufferedReader(new InputStreamReader(c.getInputStream(), java.nio.charset.StandardCharsets.UTF_8));
            String requestLine = reader.readLine();
            if (requestLine == null) return;

            String[] parts = requestLine.split(" ");
            if (parts.length < 2) return;
            String method = parts[0];
            String uri = parts[1];

            // 读取 Host 头：重定向保持同一主机（127.0.0.1 或 hook 域名均可）
            String host = "127.0.0.1:" + Port;
            String line;
            while ((line = reader.readLine()) != null && !line.isEmpty()) {
                if (line.toLowerCase().startsWith("host:")) {
                    host = line.substring(5).trim();
                }
            }

            respond(c.getOutputStream(), method, uri, host);
        } catch (Exception ignored) {
        }
    }

    private void respond(OutputStream out, String method, String uri, String host) throws IOException {
        String path = uri.split("\\?")[0];

        if (path.equals("/auth/maimai") || path.equals("/auth/chunithm")) {
            // 原版语义：hooking 标志只在授权回调被捕获、查分上传开始后由 InterceptHandler 设置，
            // 这里不标记；每次打开 hook 链接都应拿到新的授权地址。
            String type = path.endsWith("maimai") ? "maimai-dx" : "chunithm";
            if (HookManager.isHooking(type)) {
                sendHtml(out, 202, "<html><body><h1>查分进程已开始，请耐心等待</h1></body></html>");
            } else {
                String authUrl = new WahlapClient().getAuthUrl(type);
                sendRedirect(out, authUrl);
            }
        } else if (path.equals("/0") || path.equals("/1")) {
            String target = path.equals("/0") ? "maimai" : "chunithm";
            String location = "http://" + host + "/auth/" + target + "?random=" + System.currentTimeMillis();
            sendRedirect(out, location);
        } else {
            sendHtml(out, 404, "");
        }
    }

    private void sendRedirect(OutputStream out, String location) throws IOException {
        String resp = "HTTP/1.1 302 Found\r\n" +
                "Location: " + location + "\r\n" +
                "Cache-Control: no-cache, no-store, must-revalidate\r\n" +
                "Pragma: no-cache\r\n" +
                "Expires: 0\r\n" +
                "Content-Length: 0\r\n" +
                "Connection: close\r\n\r\n";
        out.write(resp.getBytes(java.nio.charset.StandardCharsets.UTF_8));
        out.flush();
    }

    private void sendHtml(OutputStream out, int status, String body) throws IOException {
        byte[] payload = body.getBytes(java.nio.charset.StandardCharsets.UTF_8);
        String resp = "HTTP/1.1 " + status + " " + (status == 202 ? "Accepted" : status == 404 ? "Not Found" : "OK") + "\r\n" +
                "Content-Type: text/html; charset=utf-8\r\n" +
                "Content-Length: " + payload.length + "\r\n" +
                "Connection: close\r\n\r\n";
        out.write(resp.getBytes(java.nio.charset.StandardCharsets.UTF_8));
        out.write(payload);
        out.flush();
    }
}
