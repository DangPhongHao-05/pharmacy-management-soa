package com.thienbao.pharmacymanagementauth.config;

import com.github.benmanes.caffeine.cache.Caffeine;
import io.github.bucket4j.caffeine.Bucket4jCaffeine;
import io.github.bucket4j.distributed.ExpirationAfterWriteStrategy;
import io.github.bucket4j.distributed.proxy.AsyncProxyManager;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

import java.time.Duration;

@Configuration
public class RateLimiterConfig {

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

}