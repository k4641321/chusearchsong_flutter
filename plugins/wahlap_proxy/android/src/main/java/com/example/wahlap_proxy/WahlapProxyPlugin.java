package com.example.wahlap_proxy;

import android.app.Activity;
import android.content.Intent;
import android.net.VpnService;

import androidx.annotation.NonNull;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;
import io.flutter.plugin.common.PluginRegistry;

import com.example.wahlap_proxy.core.hook.HookManager;
import com.example.wahlap_proxy.core.hook.InterceptHandler;
import com.example.wahlap_proxy.core.wahlap.WahlapClient;
import com.example.wahlap_proxy.vpn.core.LocalVpnService;
import com.example.wahlap_proxy.vpn.core.LocalVpnService.onStatusChangedListener;

/**
 * Flutter plugin entry: method channel + event channel bridging the ported
 * MaiproberPlus proxy (VPN hijack + auth capture) to Dart.
 */
public class WahlapProxyPlugin implements FlutterPlugin, ActivityAware, MethodCallHandler, EventChannel.StreamHandler, PluginRegistry.ActivityResultListener {
    private static final String METHOD_CHANNEL = "wahlap_proxy";
    private static final String EVENT_CHANNEL = "wahlap_proxy/events";

    private static final int REQUEST_PREPARE_VPN = 10001;

    private MethodChannel.MethodCallHandler mCallHandler;
    private MethodChannel mMethodChannel;
    private EventChannel mEventChannel;
    private EventChannel.EventSink mEventSink;
    private Activity mActivity;
    private FlutterPluginBinding mBinding;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPlugin.FlutterPluginBinding binding) {
        mBinding = binding;
        mMethodChannel = new MethodChannel(binding.getBinaryMessenger(), METHOD_CHANNEL);
        mMethodChannel.setMethodCallHandler(this);
        mEventChannel = new EventChannel(binding.getBinaryMessenger(), EVENT_CHANNEL);
        mEventChannel.setStreamHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPlugin.FlutterPluginBinding binding) {
        if (mMethodChannel != null) {
            mMethodChannel.setMethodCallHandler(null);
            mMethodChannel = null;
        }
        if (mEventChannel != null) {
            mEventChannel.setStreamHandler(null);
            mEventChannel = null;
        }
        mEventSink = null;
    }

    // ---------- ActivityAware ----------

    @Override
    public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
        mActivity = binding.getActivity();
        binding.addActivityResultListener(this);
    }

    @Override
    public void onDetachedFromActivityForConfigChanges() {
        mActivity = null;
    }

    @Override
    public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
        mActivity = binding.getActivity();
        binding.addActivityResultListener(this);
    }

    @Override
    public void onDetachedFromActivity() {
        mActivity = null;
    }

    // ---------- EventChannel.StreamHandler ----------

    @Override
    public void onListen(Object arguments, EventChannel.EventSink events) {
        mEventSink = events;

        LocalVpnService.addOnStatusChangedListener(mVpnListener);
        InterceptHandler.setListener(mAuthHookListener);
    }

    @Override
    public void onCancel(Object arguments) {
        LocalVpnService.removeOnStatusChangedListener(mVpnListener);
        InterceptHandler.setListener(null);
        mEventSink = null;
    }

    private final onStatusChangedListener mVpnListener = new onStatusChangedListener() {
        @Override
        public void onStatusChanged(String status, Boolean isRunning) {
            Activity activity = mActivity;
            EventChannel.EventSink sink = mEventSink;
            if (activity != null && sink != null) {
                activity.runOnUiThread(() -> sendEvent("status", isRunning ? "running" : "stopped", status));
            }
        }

        @Override
        public void onLogReceived(String logString) {
            Activity activity = mActivity;
            EventChannel.EventSink sink = mEventSink;
            if (activity != null && sink != null) {
                activity.runOnUiThread(() -> sendEvent("log", "log", logString));
            }
        }
    };

    private final InterceptHandler.AuthHookListener mAuthHookListener = url -> {
        // 对应原版 InterceptHandler.onAuthHook：授权回调已捕获，标记查分进行中，
        // 此时再打开 hook 链接会看到 202「查分进程已开始」。
        HookManager.markHooking(url.contains("maimai") ? "maimai-dx" : "chunithm");
        Activity activity = mActivity;
        EventChannel.EventSink sink = mEventSink;
        if (activity != null && sink != null) {
            activity.runOnUiThread(() -> sendEvent("authUrl", "authUrl", url));
        }
    };

    private void sendEvent(String type, String subType, String data) {
        EventChannel.EventSink sink = mEventSink;
        if (sink == null) return;
        Map<String, Object> event = new HashMap<>();
        event.put("type", type);
        event.put("subType", subType);
        event.put("data", data);
        sink.success(event);
    }

    // ---------- MethodCallHandler ----------

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull Result result) {
        if (WahlapClient.DebugLogFile == null && mActivity != null) {
            WahlapClient.DebugLogFile = new java.io.File(mActivity.getFilesDir(), "wahlap_debug.log").getAbsolutePath();
        }
        switch (call.method) {
            case "prepareVpn": {
                if (mActivity == null) {
                    result.error("NO_ACTIVITY", "Not attached to an activity", null);
                    return;
                }
                try {
                    Intent intent = VpnService.prepare(mActivity.getApplicationContext());
                    if (intent == null) {
                        result.success(true);
                    } else {
                        mActivity.startActivityForResult(intent, REQUEST_PREPARE_VPN);
                        result.success(false);
                    }
                } catch (Exception e) {
                    result.error("VPN_PREPARE_FAILED", e.toString(), null);
                }
                break;
            }
            case "startVpn": {
                try {
                    HookManager.startServers();
                    Intent intent = new Intent(mActivity, LocalVpnService.class);
                    mActivity.startService(intent);
                    result.success(null);
                } catch (Exception e) {
                    result.error("VPN_START_FAILED", e.toString(), null);
                }
                break;
            }
            case "stopVpn": {
                try {
                    if (LocalVpnService.Instance != null) {
                        Intent intent = new Intent(mActivity, LocalVpnService.class);
                        intent.setAction(LocalVpnService.ACTION_DISCONNECT);
                        mActivity.startService(intent);
                    }
                    HookManager.stopServers();
                    result.success(null);
                } catch (Exception e) {
                    result.error("VPN_STOP_FAILED", e.toString(), null);
                }
                break;
            }
            case "isVpnRunning": {
                result.success(LocalVpnService.IsRunning);
                break;
            }
            case "getAuthUrl": {
                final String type = call.argument("type");
                runAsync(result, () -> {
                    try {
                        String url = new WahlapClient().getAuthUrl(type);
                        return url;
                    } catch (Exception e) {
                        throw new RuntimeException(e);
                    }
                });
                break;
            }
            case "getCookieByAuthUrl": {
                final String authUrl = call.argument("authUrl");
                runAsync(result, () -> {
                    try {
                        return new WahlapClient().getCookieByAuthUrl(authUrl);
                    } catch (Exception e) {
                        throw new RuntimeException(e);
                    }
                });
                break;
            }
            case "fetchChunithmScores": {
                final String authUrl = call.argument("authUrl");
                final ArrayList<Integer> diffs = call.argument("difficulties");
                runAsync(result, () -> {
                    try {
                        return new WahlapClient().fetchChunithmScores(authUrl, toIntArray(diffs));
                    } catch (Exception e) {
                        throw new RuntimeException(e);
                    } finally {
                        // 查分结束（无论成败）解锁 hooking，允许下一次授权。
                        HookManager.clearHooking();
                    }
                });
                break;
            }
            case "fetchMaimaiScores": {
                final String authUrl = call.argument("authUrl");
                final ArrayList<Integer> diffs = call.argument("difficulties");
                runAsync(result, () -> {
                    try {
                        return new WahlapClient().fetchMaimaiScores(authUrl, toIntArray(diffs));
                    } catch (Exception e) {
                        throw new RuntimeException(e);
                    } finally {
                        HookManager.clearHooking();
                    }
                });
                break;
            }
            case "fetchChunithmMusicDetails": {
                final String authUrl = call.argument("authUrl");
                final ArrayList<Integer> idxList = call.argument("idxList");
                final ArrayList<Integer> genreList = call.argument("genreList");
                final ArrayList<Integer> diffList = call.argument("diffList");
                runAsync(result, () -> {
                    try {
                        return new WahlapClient().fetchChunithmMusicDetails(authUrl,
                                toIntArray(idxList), toIntArray(genreList), toIntArray(diffList));
                    } catch (Exception e) {
                        throw new RuntimeException(e);
                    } finally {
                        HookManager.clearHooking();
                    }
                });
                break;
            }
            case "getHookUrl": {
                // 微信会拦截 127.0.0.1 链接，因此使用被本 VPN 劫持的 hook 域名；
                // 未启动 VPN 时退回 127.0.0.1（桌面/浏览器场景仍可用）。
                final String type = call.argument("type"); // "maimai" | "chunithm"
                String path = "maimai".equals(type) ? "0" : "1";
                boolean vpnRunning = com.example.wahlap_proxy.vpn.core.LocalVpnService.IsRunning;
                String authority = vpnRunning ? "chunithm.hook" : "127.0.0.1:" + com.example.wahlap_proxy.core.proxy.HookServer.Port;
                result.success("http://" + authority + "/" + path);
                break;
            }
            default:
                result.notImplemented();
                break;
        }
    }

    private static int[] toIntArray(ArrayList<Integer> list) {
        if (list == null) {
            return new int[0];
        }
        int[] arr = new int[list.size()];
        for (int i = 0; i < list.size(); i++) {
            arr[i] = list.get(i);
        }
        return arr;
    }

    private interface Supplier {
        Object get();
    }

    private void runAsync(Result result, Supplier supplier) {
        Thread t = new Thread(() -> {
            try {
                Object value = supplier.get();
                postSuccess(result, value);
            } catch (final Exception e) {
                postError(result, e);
            }
        });
        t.setDaemon(true);
        t.start();
    }

    private void postSuccess(Result result, Object value) {
        Activity activity = mActivity;
        if (activity != null) {
            activity.runOnUiThread(() -> result.success(value));
        }
    }

    private void postError(Result result, Exception e) {
        Activity activity = mActivity;
        if (activity != null) {
            activity.runOnUiThread(() -> {
                Throwable cause = e.getCause() != null ? e.getCause() : e;
                result.error("REQUEST_FAILED", cause.toString(), null);
            });
        }
    }

    // ---------- ActivityResultListener ----------

    @Override
    public boolean onActivityResult(int requestCode, int resultCode, Intent data) {
        return false;
    }
}
