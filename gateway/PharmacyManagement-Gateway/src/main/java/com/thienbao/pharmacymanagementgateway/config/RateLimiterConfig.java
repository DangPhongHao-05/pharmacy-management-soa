package com.thienbao.pharmacymanagementgateway.config;

import com.github.benmanes.caffeine.cache.Caffeine;
import io.github.bucket4j.Bandwidth;
import io.github.bucket4j.BucketConfiguration;
import io.github.bucket4j.ConsumptionProbe;
import io.github.bucket4j.caffeine.Bucket4jCaffeine;
import io.github.bucket4j.distributed.AsyncBucketProxy;
import io.github.bucket4j.distributed.ExpirationAfterWriteStrategy;
import io.github.bucket4j.distributed.proxy.AsyncProxyManager;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Duration;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutionException;

@Configuration
public class RateLimiterConfig {

	public static final long DEFAULT_CAPACITY = 100;
	public static final Duration DEFAULT_PERIOD = Duration.ofSeconds(20);
	public static final String RATE_LIMIT_REMAINING_HEADER = "X-RateLimit-Remaining";
	public static final String RETRY_AFTER_HEADER = "X-Retry-After";

	public static final BucketConfiguration DEFAULT_BUCKET_CONFIGURATION = BucketConfiguration.builder()
			.addLimit(
					Bandwidth.builder()
							.capacity(DEFAULT_CAPACITY)
							.refillIntervally(DEFAULT_CAPACITY, DEFAULT_PERIOD)
							.build())
			.build();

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
