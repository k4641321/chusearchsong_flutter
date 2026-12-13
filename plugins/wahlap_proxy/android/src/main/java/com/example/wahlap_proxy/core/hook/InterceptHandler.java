package com.example.wahlap_proxy.core.hook;

/**
 * Ported from MaiproberPlus InterceptHandler: callback fired by
 * HttpCapturerTunnel when a plain-HTTP request to tgk-wcaime.wahlap.com
 * is captured (the OAuth token redirect).
 */
public class InterceptHandler {
    public interface AuthHookListener {
        void onAuthHook(String url);
    }

    private static volatile AuthHookListener mListener;

    public static void setListener(AuthHookListener listener) {
        mListener = listener;
    }

    public static void onAuthHook(String url) {
        AuthHookListener l = mListener;
        if (l != null) {
            l.onAuthHook(url);
        }
    }
}
