package com.thienbao.pharmacymanagementgateway.config;

import io.github.bucket4j.BucketConfiguration;
import io.github.bucket4j.ConsumptionProbe;
import io.github.bucket4j.distributed.proxy.AsyncProxyManager;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class RateLimiterConfigTest {

	@Test
	void resolvesDistinctRateLimitsPerServiceAndFallsBackToDefault() {
		RateLimiterProperties properties = new RateLimiterProperties();
		properties.setDefaultLimit(new RateLimiterProperties.ServiceRateLimit(20L, Duration.ofSeconds(20)));
		properties.setServices(Map.of(
				"auth", new RateLimiterProperties.ServiceRateLimit(5L, Duration.ofSeconds(60)),
				"core", new RateLimiterProperties.ServiceRateLimit(50L, Duration.ofSeconds(10)),
				"sale", new RateLimiterProperties.ServiceRateLimit(30L, null),
				"report", new RateLimiterProperties.ServiceRateLimit(null, Duration.ofSeconds(45))
		));

		RateLimiterProperties.ServiceRateLimit auth = properties.resolveForService("AUTH");
		assertEquals(5L, auth.getCapacity());
		assertEquals(Duration.ofSeconds(60), auth.getPeriod());

		RateLimiterProperties.ServiceRateLimit core = properties.resolveForService("core");
		assertEquals(50L, core.getCapacity());
		assertEquals(Duration.ofSeconds(10), core.getPeriod());

		RateLimiterProperties.ServiceRateLimit sale = properties.resolveForService("sale");
		assertEquals(30L, sale.getCapacity());
		assertEquals(Duration.ofSeconds(20), sale.getPeriod());

		RateLimiterProperties.ServiceRateLimit report = properties.resolveForService("report");
		assertEquals(20L, report.getCapacity());
		assertEquals(Duration.ofSeconds(45), report.getPeriod());

		RateLimiterProperties.ServiceRateLimit fallback = properties.resolveForService("unknown");
		assertEquals(20L, fallback.getCapacity());
		assertEquals(Duration.ofSeconds(20), fallback.getPeriod());
	}

	@Test
	void enforcesSeparateBucketsAndLimitsPerServiceForSameIp() {
		RateLimiterProperties properties = new RateLimiterProperties();
		properties.setServices(Map.of(
				"auth", new RateLimiterProperties.ServiceRateLimit(2L, Duration.ofSeconds(10)),
				"core", new RateLimiterProperties.ServiceRateLimit(5L, Duration.ofSeconds(30))
		));

		RateLimiterConfig config = new RateLimiterConfig(properties);
		AsyncProxyManager<String> proxyManager = config.rateLimitProxyManager();
		BucketConfiguration authBucket = config.getBucketConfiguration("auth");
		BucketConfiguration coreBucket = config.getBucketConfiguration("core");

		String ip = "127.0.0.1";
		assertTrue(RateLimiterConfig.tryConsume(proxyManager, "AUTH:" + ip, authBucket).isConsumed());
		assertTrue(RateLimiterConfig.tryConsume(proxyManager, "AUTH:" + ip, authBucket).isConsumed());

		ConsumptionProbe authBlocked = RateLimiterConfig.tryConsume(proxyManager, "AUTH:" + ip, authBucket);
		assertFalse(authBlocked.isConsumed());
		assertEquals(0L, authBlocked.getRemainingTokens());

		ConsumptionProbe coreAllowed = RateLimiterConfig.tryConsume(proxyManager, "CORE:" + ip, coreBucket);
		assertTrue(coreAllowed.isConsumed());
		assertEquals(4L, coreAllowed.getRemainingTokens());
	}

	@Test
	void rejectsNonPositiveCapacityOrPeriod() {
		assertThrows(
				IllegalArgumentException.class,
				() -> RateLimiterConfig.buildBucketConfiguration("auth", 0L, Duration.ofSeconds(10))
		);
		assertThrows(
				IllegalArgumentException.class,
				() -> RateLimiterConfig.buildBucketConfiguration("auth", -5L, Duration.ofSeconds(10))
		);
		assertThrows(
				IllegalArgumentException.class,
				() -> RateLimiterConfig.buildBucketConfiguration("core", 10L, Duration.ZERO)
		);
		assertThrows(
				IllegalArgumentException.class,
				() -> RateLimiterConfig.buildBucketConfiguration("core", 10L, Duration.ofSeconds(-1))
		);
	}

}
