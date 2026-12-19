package com.thienbao.pharmacymanagementgateway;

import com.thienbao.pharmacymanagementgateway.config.RateLimiterConfig;
import com.thienbao.pharmacymanagementgateway.service.JwtService;
import io.github.bucket4j.BucketConfiguration;
import io.github.bucket4j.ConsumptionProbe;
import io.github.bucket4j.distributed.proxy.AsyncProxyManager;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.jspecify.annotations.NonNull;
import org.springframework.cloud.gateway.server.mvc.common.MvcUtils;
import org.springframework.cloud.gateway.server.mvc.filter.LoadBalancerFilterFunctions;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.util.StringUtils;
import org.springframework.web.servlet.function.HandlerFilterFunction;
import org.springframework.web.servlet.function.RouterFunction;
import org.springframework.web.servlet.function.ServerRequest;
import org.springframework.web.servlet.function.ServerResponse;
import org.springframework.web.util.UriComponentsBuilder;

import java.net.URI;
import java.util.Locale;

import static org.springframework.cloud.gateway.server.mvc.handler.GatewayRouterFunctions.route;
import static org.springframework.cloud.gateway.server.mvc.handler.HandlerFunctions.http;
import static org.springframework.web.servlet.function.RequestPredicates.path;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Configuration
public class GatewayConfig {

	/**
	 * /api/auth
	 */
	@Bean
	public RouterFunction<ServerResponse> authRoute() {
		return getServerResponseRouterFunction(Service.AUTH);
	}

	/**
	 * /api/core
	 */
	@Bean
	public RouterFunction<ServerResponse> coreRoute() {
		return getServerResponseRouterFunction(Service.CORE);
	}

	/**
	 * /api/sale
	 */
	@Bean
	public RouterFunction<ServerResponse> saleRoute() {
		return getServerResponseRouterFunction(Service.SALE);
	}

	/**
	 * /api/report
	 */
	@Bean
	public RouterFunction<ServerResponse> reportRoute() {
		return getServerResponseRouterFunction(Service.REPORT);
	}

	JwtService jwtService;
	Environment environment;
	RateLimiterConfig rateLimiterConfig;
	AsyncProxyManager<String> rateLimitProxyManager;

	public static final String BASE_ADDRESS = "http://localhost";

	@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
	@Getter
	@AllArgsConstructor
	private enum Port {
		AUTH(8100),
		CORE(8200),
		SALE(8300),
		REPORT(8400);

		int value;
	}

	@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
	@Getter
	@AllArgsConstructor
	private enum Service {
		AUTH(
				"gateway.services.auth-url",
				BASE_ADDRESS + ":" + Port.AUTH.getValue(),
				"PharmacyManagement-Auth",
				true
		),
		CORE(
				"gateway.services.core-url",
				BASE_ADDRESS + ":" + Port.CORE.getValue(),
				"PharmacyManagement-Core",
				false
		),
		SALE(
				"gateway.services.sale-url",
				BASE_ADDRESS + ":" + Port.SALE.getValue(),
				"PharmacyManagement-Sale",
				false
		),
		REPORT(
				"gateway.services.report-url",
				BASE_ADDRESS + ":" + Port.REPORT.getValue(),
				"PharmacyManagement-Report",
				false
		);

		String propertyKey;
		String defaultUrl;
		String nameForEureka;
		boolean loadBalanced;
	}

	@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
	@Getter
	@AllArgsConstructor
	private enum Header {
		USER_ID("X-User-Id"),
		USER_USERNAME("X-User-Username"),
		USER_ROLE("X-User-Role");

		String value;
	}

	@NonNull
	private RouterFunction<ServerResponse> getServerResponseRouterFunction(Service service) {
		String name = service.name().toLowerCase(Locale.ROOT);
		var builder = route(name)
				.route(
						path("/api/" + name + "/**"), http()
				)
				.before(request -> {
					ServerRequest newServerRequest = buildNewServerRequest(request);
					URI targetUri = buildURI(service, newServerRequest);
					MvcUtils.setRequestUrl(newServerRequest, targetUri);
					return newServerRequest;
				})
				.filter(rateLimitFilter(service))
				.filter(stripDownstreamCorsHeadersFilter());

		if (service.isLoadBalanced()) {
			builder.filter(
					LoadBalancerFilterFunctions.lb(service.getNameForEureka())
			);
		}

		return builder.build();
	}

	private HandlerFilterFunction<ServerResponse, ServerResponse> stripDownstreamCorsHeadersFilter() {
		return (request, next) -> {
			ServerResponse serverResponse = next.handle(request);
			HttpHeaders headers = serverResponse.headers();
			try {
				headers.remove(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN);
				headers.remove(HttpHeaders.ACCESS_CONTROL_ALLOW_CREDENTIALS);
				headers.remove(HttpHeaders.ACCESS_CONTROL_ALLOW_METHODS);
				headers.remove(HttpHeaders.ACCESS_CONTROL_ALLOW_HEADERS);
				headers.remove(HttpHeaders.ACCESS_CONTROL_EXPOSE_HEADERS);
				headers.remove(HttpHeaders.ACCESS_CONTROL_MAX_AGE);
			} catch (UnsupportedOperationException ignored) {
				// Some gateway responses (e.g. error/429 responses) expose read-only headers.
			}
			return serverResponse;
		};
	}

	private HandlerFilterFunction<ServerResponse, ServerResponse> rateLimitFilter(Service service) {
		String serviceKey = service.name().toLowerCase(Locale.ROOT);
		BucketConfiguration bucketConfiguration = rateLimiterConfig.getBucketConfiguration(serviceKey);

		return (request, next) -> {
			String remoteAddr = request.servletRequest().getRemoteAddr();
			if (!StringUtils.hasText(remoteAddr)) {
				return ServerResponse.status(HttpStatus.FORBIDDEN).build();
			}

			ConsumptionProbe probe = RateLimiterConfig.tryConsume(
					rateLimitProxyManager,
					service.name() + ":" + remoteAddr,
					bucketConfiguration
			);
			String remaining = String.valueOf(probe.getRemainingTokens());

			if (probe.isConsumed()) {
				ServerResponse serverResponse = next.handle(request);
				serverResponse.headers().add(RateLimiterConfig.RATE_LIMIT_REMAINING_HEADER, remaining);
				return serverResponse;
			}

			return ServerResponse.status(HttpStatus.TOO_MANY_REQUESTS)
					.header(RateLimiterConfig.RATE_LIMIT_REMAINING_HEADER, remaining)
					.header(
							RateLimiterConfig.RETRY_AFTER_HEADER,
							String.valueOf(RateLimiterConfig.calculateRetryAfterSeconds(probe))
					)
					.build();
		};
	}

	private void removeHeader(ServerRequest.Builder requestBuilder) {
		requestBuilder.headers(headers -> {
			for (Header header : Header.values()) {
				headers.remove(header.getValue());
			}
		});
	}

	private void setHeader(ServerRequest.Builder requestBuilder, Authentication authentication) {
		if (
				authentication != null
						&& authentication.isAuthenticated()
						&& (authentication.getPrincipal() instanceof Jwt jwt)
		) {
			requestBuilder.headers(headers -> {
				headers.set(Header.USER_ID.getValue(), String.valueOf(jwtService.extractUserIdFromJwt(jwt)));
				headers.set(Header.USER_USERNAME.getValue(), jwtService.extractUsernameFromJwt(jwt));
				headers.set(Header.USER_ROLE.getValue(), jwtService.extractRoleFromJwt(jwt));
				System.out.println("Role: " + headers.get(Header.USER_ROLE.getValue()));
			});
		}
	}

	public ServerRequest buildNewServerRequest(ServerRequest originalServerRequest) {
		ServerRequest.Builder requestBuilder = ServerRequest.from(originalServerRequest);

		removeHeader(requestBuilder);

		Authentication authentication = SecurityContextHolder.getContext().getAuthentication();

		setHeader(requestBuilder, authentication);

		return requestBuilder.build();
	}

	private URI buildURI(Service service, ServerRequest serverRequest) {
		String baseUrl = environment.getProperty(service.getPropertyKey(), service.getDefaultUrl());
		return UriComponentsBuilder.fromUriString(baseUrl)
				.path(serverRequest.uri().getRawPath())
				.query(serverRequest.uri().getRawQuery())
				.build(true)
				.toUri();
	}

}
