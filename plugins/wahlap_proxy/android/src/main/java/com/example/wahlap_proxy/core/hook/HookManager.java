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

    private static HookServer sHookServer;
    private static HookRedirectServer sHookRedirectServer;

    public static synchronized boolean isHooking(String type) {
        return sHooking.contains(type);
    }

    public static synchronized void markHooking(String type) {
        sHooking.add(type);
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
