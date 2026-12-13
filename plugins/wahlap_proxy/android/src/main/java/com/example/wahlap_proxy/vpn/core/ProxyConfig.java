package com.example.wahlap_proxy.vpn.core;

import java.util.ArrayList;
import java.util.List;

import com.example.wahlap_proxy.vpn.tcpip.CommonMethods;

/**
 * Ported from MaiproberPlus ProxyConfig: only the parts needed for the
 * local VPN hijack (fake DNS IP range, local address, needProxy=true).
 */
public class ProxyConfig {
    public static final String TAG = "VpnProxy";
    public static ProxyConfig Instance = new ProxyConfig();

    public static String AppInstallID;
    public static String AppVersion;

    public static final int FAKE_NETWORK_MASK = CommonMethods.ipStringToInt("255.255.0.0");
    public static final int FAKE_NETWORK_IP = CommonMethods.ipStringToInt("26.25.0.0");

    public static class IPAddress {
        public String Address;
        public int PrefixLength;

        public IPAddress(String address, int prefixLength) {
            Address = address;
            PrefixLength = prefixLength;
        }
    }

    private final int m_MMTU = 1500;
    private final List<IPAddress> m_IpList = new ArrayList<>();
    private final List<String> m_DnsList = new ArrayList<>();

    public ProxyConfig() {
        // 本地 VPN 接口地址（与 MaiproberPlus 一致）
        m_IpList.add(new IPAddress("26.26.26.2", 32));
        m_DnsList.add("119.29.29.29");
        m_DnsList.add("223.5.5.5");
        m_DnsList.add("8.8.8.8");
    }

    public int getMTU() {
        return m_MMTU;
    }

    public int getDnsTTL() {
        return 10;
    }

    public List<String> getDnsList() {
        return m_DnsList;
    }

    public List<IPAddress> getIPList() {
        return m_IpList;
    }

    public IPAddress getDefaultLocalIP() {
        return m_IpList.get(0);
    }

    public String getSessionName() {
        return TAG;
    }

    /** 对所有流量进行劫持（原版忽略黑名单，直接返回 true） */
    public boolean needProxy(String host) {
        return true;
    }

    public boolean needProxy(int ip) {
        return true;
    }
}
