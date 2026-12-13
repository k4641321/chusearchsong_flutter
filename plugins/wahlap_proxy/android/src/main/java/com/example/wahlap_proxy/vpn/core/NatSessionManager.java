package com.example.wahlap_proxy.vpn.core;

import android.util.SparseArray;

import com.example.wahlap_proxy.vpn.tcpip.CommonMethods;

public class NatSessionManager {

    static final int MAX_SESSION_COUNT = 4096;
    static final long SESSION_TIMEOUT_NS = 120 * 1000000000L;
    static final SparseArray<NatSession> Sessions = new SparseArray<>();

    public static NatSession getSession(int portKey) {
        return Sessions.get(portKey);
    }

    public static int getSessionCount() {
        return Sessions.size();
    }

    static void clearExpiredSessions() {
        long now = System.nanoTime();
        for (int i = Sessions.size() - 1; i >= 0; i--) {
            NatSession session = Sessions.valueAt(i);
            if (now - session.LastNanoTime > SESSION_TIMEOUT_NS) {
                Sessions.removeAt(i);
            }
        }
    }

    public static void clearAllSessions() {
        Sessions.clear();
    }

    public static NatSession createSession(int portKey, int remoteIP, short remotePort) {
        if (Sessions.size() > MAX_SESSION_COUNT) {
            clearExpiredSessions();
        }

        NatSession session = new NatSession();
        session.LastNanoTime = System.nanoTime();
        session.RemoteIP = remoteIP;
        session.RemotePort = remotePort;

        if (session.RemoteHost == null) {
            // DNS 被劫持成假 IP（26.25.x.x）的会话必须反查回真实域名，
            // 否则隧道会尝试直连假 IP，导致 HTTPS 全部黑洞。
            String host = DnsProxy.reverseLookup(remoteIP);
            session.RemoteHost = (host != null) ? host : CommonMethods.ipIntToString(remoteIP);
        }

        Sessions.put(portKey, session);
        return session;
    }
}
