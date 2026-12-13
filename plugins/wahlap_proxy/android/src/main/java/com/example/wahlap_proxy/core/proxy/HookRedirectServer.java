package com.example.wahlap_proxy.core.proxy;

import java.io.IOException;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Ported from MaiproberPlus HttpRedirectServer (NanoHTTPD, port 9457):
 * after the auth redirect is captured, the hijacked wahlap.com:80 traffic
 * is tunneled here and this page is shown ("登录信息已获取…").
 */
public class HookRedirectServer {
    public static final int Port = 9457;

    private ServerSocket m_ServerSocket;
    private final AtomicBoolean m_Running = new AtomicBoolean(false);
    private final ExecutorService m_Executor;

    public HookRedirectServer() {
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
                } catch (IOException ignored) {
                }
            }
        }, "HookRedirectServerThread");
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
            InputStreamReader reader = new InputStreamReader(c.getInputStream(), StandardCharsets.UTF_8);
            // drain request head
            int ch;
            StringBuilder sb = new StringBuilder();
            while ((ch = reader.read()) != -1) {
                sb.append((char) ch);
                if (sb.length() >= 4 && sb.substring(sb.length() - 4).equals("\r\n\r\n")) break;
            }
            byte[] payload = ("<html><body><h1>登录信息已获取,可关闭该窗口并请切回到更新器等待分数上传!</h1></body></html>" +
                    "<script>alert('登录信息已获取,请切回到更新器等待分数上传!');</script>")
                    .getBytes(StandardCharsets.UTF_8);
            OutputStream out = c.getOutputStream();
            String resp = "HTTP/1.1 202 Accepted\r\n" +
                    "Content-Type: text/html; charset=utf-8\r\n" +
                    "Content-Length: " + payload.length + "\r\n" +
                    "Connection: close\r\n\r\n";
            out.write(resp.getBytes(StandardCharsets.UTF_8));
            out.write(payload);
            out.flush();
        } catch (Exception ignored) {
        }
    }
}
