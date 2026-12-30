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
import java.util.HashSet;
import java.util.List;
import java.util.Set;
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

    /** 中二：index 0..14 = basic,advanced,expert,master,ultima,worldsEnd,recent,home,playerData,collection,nameplate,mapIcon,trophy,playlog,courseList */
    public Map<String, String> fetchChunithmScores(String authUrl, int[] difficulties) throws IOException {
        validateAuthUrl(authUrl, "chunithm");
        authUrl = authUrl.replace("http://", "https://");
        debug("fetchChunithmScores: " + authUrl);
        ResponseData resp = fetchPage(authUrl);
        debug("auth page code body=" + (resp.body == null ? "null" : String.valueOf(resp.body.length())));
        assertNotErrorPage(resp.body, "chunithm 授权链接");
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
            assertNotErrorPage(page.body, chuniDiffName(diff));
            result.put(chuniDiffName(diff), page.body);
        }
        return result;
    }

    /**
     * 舞萌：index 0..10 = Basic,Advanced,Expert,Master,Re:Master,utage,
     * friendCode,collection,nameplate,frame,record。
     * 最佳成绩（0..4）使用 musicSort 筛选页，筛选条件必须保持不变以保证曲目解析准确。
     */
    public Map<String, String> fetchMaimaiScores(String authUrl, int[] difficulties) throws IOException {
        validateAuthUrl(authUrl, "maimai");
        authUrl = authUrl.replace("http://", "https://");
        debug("fetchMaimaiScores: " + authUrl);
        fetchPage(authUrl);
        ResponseData home = fetchPage("https://maimai.wahlap.com/maimai-mobile/home/");
        debug("home bodyLen=" + (home.body == null ? "null" : String.valueOf(home.body.length())));
        assertNotErrorPage(home.body, "maimai home");
        Map<String, String> result = new HashMap<>();
        for (int diff : difficulties) {
            String[] urls = maimaiUrls(diff);
            ResponseData page = fetchPage("https://maimai.wahlap.com/maimai-mobile/" + urls[1]);
            assertNotErrorPage(page.body, urls[0]);
            result.put(urls[0], page.body);
        }
        return result;
    }

    /**
     * 中二：逐曲抓取单曲详情页（含每曲游玩次数 / PC 数）。
     * record/musicDetail/ 是通用页面：先 POST record/musicGenre/sendMusicDetail/
     * 提交 idx + genre + diff + token 指定曲目，再 GET record/musicDetail/ 渲染。
     * 曲目三元组来自成绩列表页（basic..ultima 每曲条目的 hidden input）。
     * 详情页一次返回该曲所有已游玩难度的数据（每难度一个 .music_box 块，
     * 含分数/游玩次数/达成图标），因此同一 idx 只抓取一次，
     * 该曲每个 diff 都映射到同一份 HTML。
     * 返回 { "idx-diff": musicDetail HTML }。每曲两次请求，只传需要的曲目。
     */
    public Map<String, String> fetchChunithmMusicDetails(String authUrl, int[] idxList, int[] genreList, int[] diffList) throws IOException {
        validateAuthUrl(authUrl, "chunithm");
        authUrl = authUrl.replace("http://", "https://");
        debug("fetchChunithmMusicDetails: " + authUrl + " songs=" + idxList.length);
        ResponseData resp = fetchPage(authUrl);
        assertNotErrorPage(resp.body, "chunithm 授权链接");
        String token = getCookieValue("_t");
        Map<String, String> result = new HashMap<>();
        Set<Integer> fetched = new HashSet<>();
        for (int i = 0; i < idxList.length; i++) {
            int idx = idxList[i];
            if (!fetched.add(idx)) {
                continue;
            }
            int genre = genreList[i];
            int diff = diffList[i];
            ResponseData post = execute("POST", "https://chunithm.wahlap.com/mobile/record/musicGenre/sendMusicDetail/",
                    "idx=" + idx + "&genre=" + genre + "&diff=" + diff + "&token=" + token,
                    formHeaders(), false, false);
            debug("POST sendMusicDetail idx=" + idx + " diff=" + diff + " -> bodyLen=" + (post.body == null ? "null" : String.valueOf(post.body.length())));
            ResponseData page = fetchPage("https://chunithm.wahlap.com/mobile/record/musicDetail/");
            assertNotErrorPage(page.body, "musicDetail(idx=" + idx + ")");
            for (int j = 0; j < idxList.length; j++) {
                if (idxList[j] == idx) {
                    result.put(idxList[j] + "-" + diffList[j], page.body);
                }
            }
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

    /** 授权链接与抓取的游戏不匹配时立即报错（舞萌链接抓中二成绩只会得到错误码 200002 错误页）。 */
    private static void validateAuthUrl(String authUrl, String expected) throws IOException {
        java.util.regex.Matcher m = java.util.regex.Pattern
                .compile("/wc_auth/oauth/callback/([a-z0-9-]+)", java.util.regex.Pattern.CASE_INSENSITIVE)
                .matcher(authUrl);
        if (!m.find()) return; // 非标准链接，交由后续错误页检测兜底
        String actual = m.group(1).toLowerCase();
        boolean ok = "maimai".equals(expected) ? actual.contains("maimai") : actual.contains(expected);
        if (!ok) {
            String label = "maimai".equals(expected) ? "maimai(舞萌)" : "chunithm(中二)";
            throw new IOException("授权链接与抓取目标不匹配: 该 authUrl 是 " + actual
                    + " 的授权链接, 抓取 " + expected + " 需要使用 " + label + " 的授权链接, 请重新获取对应游戏的 hook 链接并完成授权");
        }
    }

    /** wahlap 错误页检测：形如「错误码: 200002 连接时间已过期」。正常页面不含该标记。 */
    private static void assertNotErrorPage(String body, String pageName) throws IOException {
        if (body == null) return;
        java.util.regex.Matcher m = java.util.regex.Pattern
                .compile("错误码[:：]\\s*([0-9]+)")
                .matcher(body);
        if (m.find()) {
            throw new IOException("获取 " + pageName + " 页面失败: wahlap 返回错误码 " + m.group(1)
                    + "（会话已失效或授权链接与游戏不匹配）, 请重新走一次授权流程");
        }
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
            case 9: return new String[]{null, "collection"};
            case 10: return new String[]{null, "collection/nameplate"};
            case 11: return new String[]{null, "collection/mapIcon"};
            case 12: return new String[]{null, "collection/trophy/setMain"};
            case 13: return new String[]{null, "record/playlog"};
        case 14: return new String[]{null, "record/courseList/"};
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
            case 9: return "collection";
            case 10: return "nameplate";
            case 11: return "mapIcon";
            case 12: return "trophy";
            case 13: return "playlog";
        case 14: return "courseList";
        }
        throw new IllegalArgumentException("chunithm difficulty index: " + diff);
    }

    /**
     * maimai 页面表：返回 {结果名, 相对 maimai-mobile/ 的路径}。
     * 最佳成绩（musicSort）筛选条件必须保持不变，否则可能导致曲目解析不准确。
     */
    static String[] maimaiUrls(int diff) {
        final String base = "record/musicSort/search/?search=V&sort=1&playCheck=on&diff=";
        switch (diff) {
            case 0: return new String[]{"Basic", base + "Basic"};
            case 1: return new String[]{"Advanced", base + "Advanced"};
            case 2: return new String[]{"Expert", base + "Expert"};
            case 3: return new String[]{"Master", base + "Master"};
            case 4: return new String[]{"Re:Master", base + "Re:Master"};
            case 5: return new String[]{"utage", "record/musicGenre/search/?genre=99&diff=10"};
            case 6: return new String[]{"friendCode", "friend/userFriendCode/"};
            case 7: return new String[]{"collection", "collection/"};
            case 8: return new String[]{"nameplate", "collection/nameplate/"};
            case 9: return new String[]{"frame", "collection/frame/"};
            case 10: return new String[]{"record", "record/"};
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
