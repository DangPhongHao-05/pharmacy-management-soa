package com.thienbao.pharmacymanagementgateway.config;

import com.github.benmanes.caffeine.cache.Caffeine;
import io.github.bucket4j.Bandwidth;
import io.github.bucket4j.BucketConfiguration;
import io.github.bucket4j.ConsumptionProbe;
import io.github.bucket4j.caffeine.Bucket4jCaffeine;
import io.github.bucket4j.distributed.AsyncBucketProxy;
import io.github.bucket4j.distributed.ExpirationAfterWriteStrategy;
import io.github.bucket4j.distributed.proxy.AsyncProxyManager;
import lombok.RequiredArgsConstructor;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Duration;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutionException;

@RequiredArgsConstructor
@EnableConfigurationProperties(RateLimiterProperties.class)
@Configuration
public class RateLimiterConfig {

	public static final long DEFAULT_CAPACITY = 20;
	public static final Duration DEFAULT_PERIOD = Duration.ofSeconds(20);
	public static final String RATE_LIMIT_REMAINING_HEADER = "X-RateLimit-Remaining";
	public static final String RETRY_AFTER_HEADER = "X-Retry-After";

	private final RateLimiterProperties rateLimiterProperties;
	private final Map<String, BucketConfiguration> serviceBucketConfigurations = new ConcurrentHashMap<>();

	public BucketConfiguration getBucketConfiguration(String serviceName) {
		String normalized = serviceName == null ? "default" : serviceName.trim().toLowerCase(Locale.ROOT);
		return serviceBucketConfigurations.computeIfAbsent(normalized, key -> {
			RateLimiterProperties.ServiceRateLimit limit = rateLimiterProperties.resolveForService(key);
			return buildBucketConfiguration(key, limit.getCapacity(), limit.getPeriod());
		});
	}

	public static BucketConfiguration buildBucketConfiguration(String serviceName, Long capacity, Duration period) {
		if (capacity == null || capacity <= 0) {
			throw new IllegalArgumentException("Rate limit capacity must be > 0 for service: " + serviceName);
		}
		if (period == null || period.isZero() || period.isNegative()) {
			throw new IllegalArgumentException("Rate limit period must be > 0 for service: " + serviceName);
		}
		return BucketConfiguration.builder()
				.addLimit(
						Bandwidth.builder()
								.capacity(capacity)
								.refillIntervally(capacity, period)
								.build())
				.build();
	}

	@Bean
	public AsyncProxyManager<String> rateLimitProxyManager() {
		return Bucket4jCaffeine.<String>builderFor(
						Caffeine.newBuilder()
								.maximumSize(10_000)
				)
				.expirationAfterWrite(
						ExpirationAfterWriteStrategy
								.basedOnTimeForRefillingBucketUpToMax(
										Duration.ofMinutes(10)
								)
				)
				.build()
				.asAsync();
	}

	public static ConsumptionProbe tryConsume(
			AsyncProxyManager<String> proxyManager,
			String key,
			BucketConfiguration configuration
	) {
		AsyncBucketProxy bucket = proxyManager.builder()
				.build(key, () -> CompletableFuture.completedFuture(configuration));
		try {
			return bucket.tryConsumeAndReturnRemaining(1).get();
		} catch (InterruptedException ex) {
			Thread.currentThread().interrupt();
			throw new IllegalStateException("Interrupted while checking rate limit", ex);
		} catch (ExecutionException ex) {
			throw new IllegalStateException("Failed to evaluate rate limit", ex.getCause());
		}
	}

	public static long calculateRetryAfterSeconds(ConsumptionProbe probe) {
		long nanosToWait = probe.getNanosToWaitForRefill();
		if (nanosToWait <= 0) {
			return 0L;
		}
		return Math.max(1L, (nanosToWait + 999_999_999L) / 1_000_000_000L);
	}

}
