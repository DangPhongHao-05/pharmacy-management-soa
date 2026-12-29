package com.thienbao.pharmacymanagementauth.util;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.web.context.request.RequestAttributes;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import java.util.Locale;

public final class ClientInfoUtils {

	private static final int MAX_USER_AGENT_LENGTH = 512;

	private ClientInfoUtils() {
	}

	private static HttpServletRequest currentRequest() {
		RequestAttributes attributes = RequestContextHolder.getRequestAttributes();
		if (attributes instanceof ServletRequestAttributes servletAttributes) {
			return servletAttributes.getRequest();
		}
		return null;
	}

	public static String extractIpAddress() {
		HttpServletRequest request = currentRequest();
		if (request == null) {
			return "Không xác định";
		}

		String forwardedFor = request.getHeader("X-Forwarded-For");
		if (forwardedFor != null && !forwardedFor.isBlank()) {
			String firstIp = forwardedFor.split(",")[0].trim();
			if (!firstIp.isEmpty()) {
				return firstIp;
			}
		}

		String realIp = request.getHeader("X-Real-IP");
		if (realIp != null && !realIp.isBlank()) {
			return realIp.trim();
		}

		String remoteAddr = request.getRemoteAddr();
		if (remoteAddr != null && !remoteAddr.isBlank()) {
			return remoteAddr.trim();
		}

		return "Không xác định";
	}

	public static String extractUserAgent() {
		HttpServletRequest request = currentRequest();
		if (request == null) {
			return "";
		}
		String userAgent = request.getHeader("User-Agent");
		if (userAgent == null) {
			return "";
		}
		String trimmed = userAgent.trim();
		return trimmed.length() > MAX_USER_AGENT_LENGTH
				? trimmed.substring(0, MAX_USER_AGENT_LENGTH)
				: trimmed;
	}

	public static String resolveDeviceName(String userAgent) {
		if (userAgent == null || userAgent.isBlank()) {
			return "Thiết bị không xác định";
		}

		String ua = userAgent.toLowerCase(Locale.ROOT);
		if (ua.contains("dart/") || ua.contains("flutter")) {
			String os = detectOs(ua);
			return os != null ? "Ứng dụng Flutter (" + os + ")" : "Ứng dụng Flutter";
		}
		if (ua.contains("postman")) {
			return "Postman";
		}
		if (ua.contains("curl/")) {
			return "cURL";
		}

		String browser = detectBrowser(ua);
		String os = detectOs(ua);
		if (browser != null && os != null) {
			return browser + " trên " + os;
		}
		if (browser != null) {
			return browser;
		}
		if (os != null) {
			return "Thiết bị " + os;
		}
		return "Trình duyệt / Client không xác định";
	}

	private static String detectBrowser(String ua) {
		if (ua.contains("edg/") || ua.contains("edga/") || ua.contains("edgios/")) {
			return "Edge";
		}
		if (ua.contains("opr/") || ua.contains("opera")) {
			return "Opera";
		}
		if (ua.contains("chrome/") || ua.contains("crios/")) {
			return "Chrome";
		}
		if (ua.contains("firefox/") || ua.contains("fxios/")) {
			return "Firefox";
		}
		if (ua.contains("safari/")) {
			return "Safari";
		}
		return null;
	}

	private static String detectOs(String ua) {
		if (ua.contains("windows")) {
			return "Windows";
		}
		if (ua.contains("android")) {
			return "Android";
		}
		if (ua.contains("iphone") || ua.contains("ipad") || ua.contains("ipod")) {
			return "iOS";
		}
		if (ua.contains("mac os x") || ua.contains("macintosh")) {
			return "macOS";
		}
		if (ua.contains("linux")) {
			return "Linux";
		}
		return null;
	}

}
