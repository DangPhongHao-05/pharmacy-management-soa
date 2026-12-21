package com.thienbao.pharmacymanagementgateway.config;

import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.convert.DurationUnit;

import java.time.Duration;
import java.time.temporal.ChronoUnit;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

@Getter
@Setter
@ConfigurationProperties(prefix = "gateway.rate-limit")
public class RateLimiterProperties {

	private ServiceRateLimit defaultLimit = new ServiceRateLimit();
	private Map<String, ServiceRateLimit> services = new HashMap<>();

	public ServiceRateLimit resolveForService(String serviceName) {
		ServiceRateLimit override = serviceName == null
				? null
				: services.get(serviceName.trim().toLowerCase(Locale.ROOT));

		Long resolvedCapacity = override != null && override.getCapacity() != null
				? override.getCapacity()
				: defaultLimit != null && defaultLimit.getCapacity() != null
						? defaultLimit.getCapacity()
						: RateLimiterConfig.DEFAULT_CAPACITY;

		Duration resolvedPeriod = override != null && override.getPeriod() != null
				? override.getPeriod()
				: defaultLimit != null && defaultLimit.getPeriod() != null
						? defaultLimit.getPeriod()
						: RateLimiterConfig.DEFAULT_PERIOD;

		return new ServiceRateLimit(resolvedCapacity, resolvedPeriod);
	}

	@Getter
	@Setter
	@NoArgsConstructor
	@AllArgsConstructor
	public static class ServiceRateLimit {
		private Long capacity = RateLimiterConfig.DEFAULT_CAPACITY;

		@DurationUnit(ChronoUnit.SECONDS)
		private Duration period = RateLimiterConfig.DEFAULT_PERIOD;
	}

}
