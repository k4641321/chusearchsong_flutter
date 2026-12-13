package com.example.wahlap_proxy.core.wahlap;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.net.CookieManager;
import java.net.CookiePolicy;
import java.net.HttpCookie;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.zip.GZIPInputStream;

/**
 * Ported from MaiproberPlus WechatRequestUtil + Utils.kt (ktor CIO client),
 * re-implemented on HttpURLConnection with a CookieManager so no external
 * dependencies are needed.
 *
 * Key behavior kept:
 *  - WX Windows UA
 *  - getAuthUrl: GET https://tgk-wcaime.wahlap.com/wc_auth/oauth/authorize/{type},
 *    take the FINAL request URL and downgrade redirect_uri=https -> http
 *  - getCookieByAuthUrl: GET authUrl then maimai home with wahlap headers
 *  - fetchChunithmScores / fetchMaimaiScores: score pages per difficulty
 */
public class WahlapClient {
    public static final String WX_WINDOWS_UA =
            "Mozilla/5.0 (Windows NT 6.1; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) " +
                    "Chrome/81.0.4044.138 Safari/537.36 NetType/WIFI " +
                    "MicroMessenger/7.0.20.1781(0x6700143B) WindowsWechat(0x6307001e)";

    private static final int TIMEOUT = 30000;

    /** 调试日志文件（绝对路径），由插件侧注入；为 null 时不落盘。 */
    public static volatile String DebugLogFile;

    private final CookieManager m_CookieManager;

    public WahlapClient() {
        m_CookieManager = new CookieManager();
        m_CookieManager.setCookiePolicy(CookiePolicy.ACCEPT_ALL);
    }

    private static void debug(String line) {
        String path = DebugLogFile;
        if (path == null) return;
        try {
            java.io.FileWriter fw = new java.io.FileWriter(path, true);
            fw.write(System.currentTimeMillis() + " " + line + "\n");
            fw.close();
        } catch (IOException ignored) {
        }
    }

    /**
     * 手动跟随 30x 重定向链（等价 ktor 默认行为：每一跳的 Set-Cookie 都入库存）。
     * HttpURLConnection 的自动跟随不跨协议，且这里需要每跳都收 cookie。
     */
    private ResponseData fetchPage(String urlStr) throws IOException {
        ResponseData rd = execute("GET", urlStr, null, defaultWahlapHeaders(), false, false);
        int hops = 0;
        while (rd.nextLocation != null && hops < 10) {
            String next = resolveUrl(rd.finalUrl, rd.nextLocation);
            debug("follow redirect -> " + next);
            rd = execute("GET", next, null, defaultWahlapHeaders(), false, false);
            hops++;
        }
        return rd;
    }

    public String getAuthUrl(String type) throws IOException {
        // 不自动跟随重定向：需要拿到最终 URL（授权链接）
        ResponseData resp = execute("GET", "https://tgk-wcaime.wahlap.com/wc_auth/oauth/authorize/" + type, null, null, false, true);
        return resp.finalUrl.replace("redirect_uri=https", "redirect_uri=http");
    }

    public List<HttpCookie> getCookieByAuthUrl(String authUrl) throws IOException {
        // 对应原版 InterceptHandler：authUrl.replace("http", "https")。
        // 抓取必须走 https：明文 80 端口会被自身 VPN/代理劫持到本地回执页，拿不到 cookie。
        authUrl = authUrl.replace("http://", "https://");
        debug("getCookieByAuthUrl: " + authUrl);
        fetchPage(authUrl);
        fetchPage("https://maimai.wahlap.com/maimai-mobile/home/");
        List<HttpCookie> cookies = new ArrayList<>();
        cookies.addAll(m_CookieManager.getCookieStore().get(URI.create("https://maimai.wahlap.com/")));
        cookies.addAll(m_CookieManager.getCookieStore().get(URI.create("https://tgk-wcaime.wahlap.com/")));
        return cookies;
    }

    /** 中二：index 0..8 = basic,advanced,expert,master,ultima,worldsEnd,recent,home,playerData */
    public Map<String, String> fetchChunithmScores(String authUrl, int[] difficulties) throws IOException {
        authUrl = authUrl.replace("http://", "https://");
        debug("fetchChunithmScores: " + authUrl);
        ResponseData resp = fetchPage(authUrl);
        debug("auth page code body=" + (resp.body == null ? "null" : String.valueOf(resp.body.length())));
        if (resp.body != null && resp.body.contains("错误")) {
            throw new IOException("获取中二节奏成绩失败: 登录公众号失败");
        }
        String token = getCookieValue("_t");
        debug("_t token=" + token);
        Map<String, String> result = new HashMap<>();
        for (int diff : difficulties) {
            String[] urls = chuniUrls(diff);
            if (urls[0] != null) {
                ResponseData post = execute("POST", "https://chunithm.wahlap.com/mobile/" + urls[0],
                        "genre=99&token=" + token,
                        formHeaders(), false, false);
                debug("POST " + urls[0] + " -> bodyLen=" + (post.body == null ? "null" : String.valueOf(post.body.length())));
            }
            ResponseData page = fetchPage("https://chunithm.wahlap.com/mobile/" + urls[1]);
            debug("GET " + urls[1] + " -> bodyLen=" + (page.body == null ? "null" : String.valueOf(page.body.length())));
            result.put(chuniDiffName(diff), page.body);
        }
        return result;
    }

    /** 舞萌：index 0..4 = Basic,Advanced,Expert,Master,Re:Master */
    public Map<String, String> fetchMaimaiScores(String authUrl, int[] difficulties) throws IOException {
        authUrl = authUrl.replace("http://", "https://");
        debug("fetchMaimaiScores: " + authUrl);
        fetchPage(authUrl);
        ResponseData home = fetchPage("https://maimai.wahlap.com/maimai-mobile/home/");
        debug("home bodyLen=" + (home.body == null ? "null" : String.valueOf(home.body.length())));
        if (home.body != null && home.body.contains("错误")) {
            throw new IOException("获取舞萌成绩失败: 登录失败");
        }
        Map<String, String> result = new HashMap<>();
        for (int diff : difficulties) {
            ResponseData page = fetchPage(
                    "https://maimai.wahlap.com/maimai-mobile/record/musicGenre/search/?genre=99&diff=" + maimaiDiffName(diff));
            result.put(maimaiDiffName(diff), page.body);
        }
        return result;
    }

    private String getCookieValue(String name) {
        for (HttpCookie cookie : m_CookieManager.getCookieStore().getCookies()) {
            if (cookie.getName().equals(name)) {
                return cookie.getValue();
            }
        }
        return null;
    }

    static String[] chuniUrls(int diff) {
        switch (diff) {
            case 0: return new String[]{"record/musicGenre/sendBasic", "record/musicGenre/basic"};
            case 1: return new String[]{"record/musicGenre/sendAdvanced", "record/musicGenre/advanced"};
            case 2: return new String[]{"record/musicGenre/sendExpert", "record/musicGenre/expert"};
            case 3: return new String[]{"record/musicGenre/sendMaster", "record/musicGenre/master"};
            case 4: return new String[]{"record/musicGenre/sendUltima", "record/musicGenre/ultima"};
            case 5: return new String[]{null, "record/worldsEndList/"};
            case 6: return new String[]{null, "home/playerData/ratingDetailRecent/"};
            case 7: return new String[]{null, "home/"};
            case 8: return new String[]{null, "home/playerData"};
        }
        throw new IllegalArgumentException("chunithm difficulty index: " + diff);
    }

    static String chuniDiffName(int diff) {
        switch (diff) {
            case 0: return "basic";
            case 1: return "advanced";
            case 2: return "expert";
            case 3: return "master";
            case 4: return "ultima";
            case 5: return "worldsEnd";
            case 6: return "recent";
            case 7: return "home";
            case 8: return "playerData";
        }
        throw new IllegalArgumentException("chunithm difficulty index: " + diff);
    }

    static String maimaiDiffName(int diff) {
        switch (diff) {
            case 0: return "Basic";
            case 1: return "Advanced";
            case 2: return "Expert";
            case 3: return "Master";
            case 4: return "Re:Master";
        }
        throw new IllegalArgumentException("maimai difficulty index: " + diff);
    }

    private static Map<String, String> defaultWahlapHeaders() {
        Map<String, String> h = new HashMap<>();
        h.put("Connection", "keep-alive");
        h.put("Upgrade-Insecure-Requests", "1");
        h.put("User-Agent", WX_WINDOWS_UA);
        h.put("Accept", "text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,image/apng,*/*;q=0.8,application/signed-exchange;v=b3;q=0.9");
        h.put("Sec-Fetch-Site", "none");
        h.put("Sec-Fetch-Mode", "navigate");
        h.put("Sec-Fetch-User", "?1");
        h.put("Sec-Fetch-Dest", "document");
        h.put("Accept-Encoding", "gzip");
        h.put("Accept-Language", "zh-CN,zh;q=0.9,en-US;q=0.8,en;q=0.7");
        return h;
    }

    private static Map<String, String> formHeaders() {
        Map<String, String> h = new HashMap<>();
        h.put("Content-Type", "application/x-www-form-urlencoded");
        h.put("User-Agent", WX_WINDOWS_UA);
        h.put("Accept-Encoding", "gzip");
        return h;
    }

    private static class ResponseData {
        String body;
        String finalUrl;
        String nextLocation;
    }

    private ResponseData execute(String method, String urlStr, String body, Map<String, String> headers, boolean followRedirects, boolean captureFinalUrl) throws IOException {
        URL url = new URL(urlStr);
        HttpURLConnection conn = (HttpURLConnection) url.openConnection();
        conn.setConnectTimeout(TIMEOUT);
        conn.setReadTimeout(TIMEOUT);
        conn.setRequestMethod(method);
        conn.setInstanceFollowRedirects(followRedirects);
        if (headers != null) {
            for (Map.Entry<String, String> e : headers.entrySet()) {
                conn.setRequestProperty(e.getKey(), e.getValue());
            }
        }
        // 添加 cookies
        URI uri = toUri(url);
        if (uri != null) {
            try {
                Map<String, List<String>> cookieHeaders = m_CookieManager.get(uri, Map.of());
                for (Map.Entry<String, List<String>> e : cookieHeaders.entrySet()) {
                    StringBuilder sb = new StringBuilder();
                    for (String v : e.getValue()) sb.append(v).append("; ");
                    if (sb.length() > 0) sb.setLength(sb.length() - 2);
                    conn.setRequestProperty(e.getKey(), sb.toString());
                }
            } catch (IOException ignored) {
            }
        }
        if (body != null) {
            conn.setDoOutput(true);
            byte[] payload = body.getBytes(StandardCharsets.UTF_8);
            conn.setFixedLengthStreamingMode(payload.length);
            try (java.io.OutputStream os = conn.getOutputStream()) {
                os.write(payload);
            }
        }

        int code = conn.getResponseCode();
        ResponseData rd = new ResponseData();
        rd.finalUrl = conn.getURL().toString();
        if (code >= 200 && code < 300) {
            rd.body = readBody(conn);
        } else if (code >= 300 && code < 400) {
            // store cookies from the redirect response
            storeCookies(conn, uri);
            if (captureFinalUrl) {
                // 手动跟随重定向以获取最终 URL
                String next = conn.getHeaderField("Location");
                String current = urlStr;
                int hops = 0;
                while (next != null && hops < 10) {
                    current = resolveUrl(current, next);
                    ResponseData r2 = execute("GET", current, null, null, false, false);
                    rd.finalUrl = r2.finalUrl;
                    if (r2.body != null && !r2.body.isEmpty()) {
                        break;
                    }
                    next = r2.nextLocation;
                    hops++;
                }
            }
            rd.body = "";
        } else {
            rd.body = readBody(conn);
        }
        if (uri != null) {
            storeCookies(conn, uri);
        }
        rd.nextLocation = conn.getHeaderField("Location");
        conn.disconnect();
        return rd;
    }

    private static String resolveUrl(String base, String location) {
        try {
            return new URL(new URL(base), location).toString();
        } catch (IOException e) {
            return location;
        }
    }

    private static URI toUri(URL url) {
        try {
            return url.toURI();
        } catch (java.net.URISyntaxException e) {
            return null;
        }
    }

    private void storeCookies(HttpURLConnection conn, URI uri) {
        Map<String, List<String>> headerFields = conn.getHeaderFields();
        List<String> setCookies = headerFields.get("Set-cookie");
        if (setCookies == null) {
            // try lowercase key
            for (Map.Entry<String, List<String>> e : headerFields.entrySet()) {
                if (e.getKey() != null && e.getKey().equalsIgnoreCase("set-cookie")) {
                    setCookies = e.getValue();
                    break;
                }
            }
        }
        if (setCookies != null) {
            for (String value : setCookies) {
                try {
                    m_CookieManager.put(uri, java.util.Collections.singletonMap("Set-cookie", java.util.Collections.singletonList(value)));
                } catch (IOException ignored) {
                }
            }
        }
    }

    private static String readBody(HttpURLConnection conn) throws IOException {
        java.io.InputStream is;
        try {
            is = conn.getInputStream();
        } catch (IOException e) {
            is = conn.getErrorStream();
            if (is == null) throw e;
        }
        boolean gzip = false;
        String enc = conn.getContentEncoding();
        if (enc != null && enc.toLowerCase().contains("gzip")) gzip = true;
        if (gzip) {
            is = new GZIPInputStream(is);
        }
        StringBuilder sb = new StringBuilder();
        try (BufferedReader reader = new BufferedReader(new InputStreamReader(is, StandardCharsets.UTF_8))) {
            char[] buf = new char[4096];
            int n;
            while ((n = reader.read(buf)) > 0) {
                sb.append(buf, 0, n);
            }
        }
        return sb.toString();
    }
}
