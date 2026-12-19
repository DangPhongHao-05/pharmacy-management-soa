package com.thienbao.pharmacymanagementauth;

import com.netflix.appinfo.EurekaInstanceConfig;
import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.env.Environment;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.util.StringUtils;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.net.InetAddress;
import java.net.UnknownHostException;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.concurrent.atomic.AtomicLong;

@Slf4j
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
public class InstanceController {

	Environment environment;
	ObjectProvider<EurekaInstanceConfig> eurekaInstanceConfigProvider;
	String fallbackInstanceId;
	AtomicLong requestCounter = new AtomicLong(0);

	public InstanceController(
			Environment environment,
			ObjectProvider<EurekaInstanceConfig> eurekaInstanceConfigProvider,
			@Value("${eureka.instance.instance-id:unknown}") String fallbackInstanceId
	) {
		this.environment = environment;
		this.eurekaInstanceConfigProvider = eurekaInstanceConfigProvider;
		this.fallbackInstanceId = fallbackInstanceId;
	}

	@GetMapping("/api/auth/instance")
	public ResponseEntity<Map<String, Object>> getInstance() {
		long requestCount = requestCounter.incrementAndGet();
		EurekaInstanceConfig eurekaConfig = eurekaInstanceConfigProvider.getIfAvailable();

		String resolvedInstanceId = (eurekaConfig != null && StringUtils.hasText(eurekaConfig.getInstanceId()))
				? eurekaConfig.getInstanceId()
				: fallbackInstanceId;
		String hostname = resolveHostname(eurekaConfig);
		String ip = resolveIp(eurekaConfig);
		String port = environment.getProperty(
				"local.server.port",
				environment.getProperty("server.port", "unknown")
		);
		String timestamp = Instant.now().toString();

		log.info(
				"Handled /api/auth/instance [hostname={}, ip={}, instanceId={}, requestCount={}]",
				hostname,
				ip,
				resolvedInstanceId,
				requestCount
		);

		Map<String, Object> body = new LinkedHashMap<>();
		body.put("instanceId", resolvedInstanceId);
		body.put("hostname", hostname);
		body.put("ip", ip);
		body.put("port", port);
		body.put("requestCount", requestCount);
		body.put("timestamp", timestamp);

		return ResponseEntity.ok()
				.cacheControl(CacheControl.noStore())
				.header("X-Instance-Id", resolvedInstanceId)
				.header("X-Instance-Hostname", hostname)
				.body(body);
	}

	private String resolveHostname(EurekaInstanceConfig eurekaConfig) {
		try {
			String localHostName = InetAddress.getLocalHost().getHostName();
			if (StringUtils.hasText(localHostName)) {
				return localHostName;
			}
		} catch (UnknownHostException ignored) {
			// Fall back to Eureka configuration when local host resolution fails.
		}
		if (eurekaConfig != null && StringUtils.hasText(eurekaConfig.getHostName(false))) {
			return eurekaConfig.getHostName(false);
		}
		return "unknown";
	}

	private String resolveIp(EurekaInstanceConfig eurekaConfig) {
		if (eurekaConfig != null && StringUtils.hasText(eurekaConfig.getIpAddress())) {
			return eurekaConfig.getIpAddress();
		}
		try {
			return InetAddress.getLocalHost().getHostAddress();
		} catch (UnknownHostException ignored) {
			return "unknown";
		}
	}

}
