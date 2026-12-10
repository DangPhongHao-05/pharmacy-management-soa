package com.thienbao.pharmacymanagementauth.filter;

import com.thienbao.pharmacymanagementauth.config.RateLimiterConfig;
import io.github.bucket4j.ConsumptionProbe;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class AuthRateLimitFilterTest {

	private MockMvc mockMvc;

	@BeforeEach
	void setUp() {
		RateLimiterConfig rateLimiterConfig = new RateLimiterConfig();
		AuthRateLimitFilter filter = new AuthRateLimitFilter(rateLimiterConfig.rateLimitProxyManager());
		mockMvc = MockMvcBuilders.standaloneSetup(new DummyController())
				.addFilters(filter)
				.build();
	}

	@Test
	void allowsUpToCapacityThenReturns429PerIp() throws Exception {
		for (int i = 0; i < RateLimiterConfig.DEFAULT_CAPACITY; i++) {
			long expectedRemaining = RateLimiterConfig.DEFAULT_CAPACITY - 1 - i;
			mockMvc.perform(post("/api/auth/signin")
							.with(req -> {
								req.setRemoteAddr("10.0.0.1");
								return req;
							})
							.contentType(MediaType.APPLICATION_JSON)
							.content("{\"username\":\"u\",\"password\":\"p\"}"))
					.andExpect(status().isOk())
					.andExpect(header().string("X-RateLimit-Remaining", String.valueOf(expectedRemaining)))
					.andExpect(header().doesNotExist(RateLimiterConfig.RETRY_AFTER_HEADER));
		}

		MvcResult rejectedResult = mockMvc.perform(post("/api/auth/signin")
						.with(req -> {
							req.setRemoteAddr("10.0.0.1");
							return req;
						})
						.contentType(MediaType.APPLICATION_JSON)
						.content("{\"username\":\"u\",\"password\":\"p\"}"))
				.andExpect(status().isTooManyRequests())
				.andExpect(header().string(RateLimiterConfig.RATE_LIMIT_REMAINING_HEADER, "0"))
				.andExpect(header().exists(RateLimiterConfig.RETRY_AFTER_HEADER))
				.andExpect(jsonPath("$.success").value(false))
				.andExpect(jsonPath("$.code").value(429))
				.andExpect(jsonPath("$.message").value("Too many requests"))
				.andReturn();

		long retryAfter = Long.parseLong(
				rejectedResult.getResponse().getHeader(RateLimiterConfig.RETRY_AFTER_HEADER)
		);
		assertThat(retryAfter).isBetween(1L, RateLimiterConfig.DEFAULT_PERIOD.toSeconds());

		// A different IP has its own bucket and is unaffected.
		mockMvc.perform(post("/api/auth/signin")
						.with(req -> {
							req.setRemoteAddr("10.0.0.2");
							return req;
						})
						.contentType(MediaType.APPLICATION_JSON)
						.content("{\"username\":\"u\",\"password\":\"p\"}"))
				.andExpect(status().isOk())
				.andExpect(header().string("X-RateLimit-Remaining", String.valueOf(RateLimiterConfig.DEFAULT_CAPACITY - 1)));
	}

	@Test
	void skipsNonAuthRoutes() throws Exception {
		for (int i = 0; i < RateLimiterConfig.DEFAULT_CAPACITY + 2; i++) {
			mockMvc.perform(get("/api/core/ping")
							.with(req -> {
								req.setRemoteAddr("10.0.0.3");
								return req;
							}))
					.andExpect(status().isOk())
					.andExpect(header().doesNotExist("X-RateLimit-Remaining"));
		}
	}

	@Test
	void calculatesRetryAfterSecondsRoundingUp() {
		assertThat(RateLimiterConfig.calculateRetryAfterSeconds(ConsumptionProbe.consumed(4, 0))).isZero();
		assertThat(RateLimiterConfig.calculateRetryAfterSeconds(ConsumptionProbe.rejected(0, 1L, 0))).isEqualTo(1L);
		assertThat(RateLimiterConfig.calculateRetryAfterSeconds(ConsumptionProbe.rejected(0, 1_500_000_000L, 0))).isEqualTo(2L);
		assertThat(RateLimiterConfig.calculateRetryAfterSeconds(ConsumptionProbe.rejected(0, 20_000_000_000L, 0))).isEqualTo(20L);
	}

	@RestController
	private static class DummyController {

		@PostMapping("/api/auth/signin")
		String signIn() {
			return "ok";
		}

		@GetMapping("/api/core/ping")
		String ping() {
			return "pong";
		}

	}

}
