package com.example.wahlap_proxy.core.hook;

import android.content.Context;

import com.example.wahlap_proxy.core.proxy.HookRedirectServer;
import com.example.wahlap_proxy.core.proxy.HookServer;

import java.util.HashSet;
import java.util.Set;

/**
 * Manages the lifecycle of the two hook servers (ports 8284 and 9457),
 * mirroring MaiproberPlus HttpServerService.
 */
public class HookManager {
    private static final Set<String> sHooking = new HashSet<>();

    /** hooking 置位时间；超过 HOOK_TIMEOUT 自动失效（用户放弃登录后解锁）。 */
    private static long sHookingSince = 0L;

    /** hooking 最长保持时间：10 分钟。 */
    private static final long HOOK_TIMEOUT_MS = 10L * 60L * 1000L;

    private static HookServer sHookServer;
    private static HookRedirectServer sHookRedirectServer;

    public static synchronized boolean isHooking(String type) {
        if (sHooking.contains(type)) {
            if (System.currentTimeMillis() - sHookingSince > HOOK_TIMEOUT_MS) {
                // 超时自动解锁，避免永远只看到「查分进程已开始」。
                sHooking.clear();
            } else {
                return true;
            }
        }
        return false;
    }

    public static synchronized void markHooking(String type) {
        sHooking.add(type);
        sHookingSince = System.currentTimeMillis();
    }

    public static synchronized void clearHooking() {
        sHooking.clear();
    }

    public static synchronized void startServers() throws Exception {
        if (sHookServer == null) {
            sHookServer = new HookServer();
            sHookServer.start();
        }
        if (sHookRedirectServer == null) {
            sHookRedirectServer = new HookRedirectServer();
            sHookRedirectServer.start();
        }
    }

    public static synchronized void stopServers() {
        if (sHookServer != null) {
            sHookServer.stop();
            sHookServer = null;
        }
        if (sHookRedirectServer != null) {
            sHookRedirectServer.stop();
            sHookRedirectServer = null;
        }
        clearHooking();
    }
}
