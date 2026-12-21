package com.thienbao.pharmacymanagementauth.constant;

import java.util.ArrayList;
import java.util.List;

public final class ClientConstant {

	public static final List<String> ALLOWED_ORIGIN_LIST = new ArrayList<>(
			List.of(
					"http://localhost:5173",
					"http://localhost:8000",
					"http://localhost:3200",
					"https://iclass.website",
					"https://class-management-system-frontend.fly.dev"
			)
	);

	public static final List<String> ALLOWED_ORIGIN_PATTERNS = new ArrayList<>(
			List.of(
					"http://localhost:*",
					"https://localhost:*",
					"http://127.0.0.1:*",
					"https://127.0.0.1:*",
					"http://192.168.*:*",
					"https://192.168.*:*",
					"http://10.*:*",
					"https://10.*:*",
					"http://172.*:*",
					"https://172.*:*",
					"https://*.trycloudflare.com",
					"https://*.ngrok-free.app",
					"https://iclass.website",
					"https://class-management-system-frontend.fly.dev"
			)
	);

}
