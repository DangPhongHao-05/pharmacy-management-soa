package com.thienbao.pharmacymanagementgateway;

import com.thienbao.pharmacymanagementgateway.config.RateLimiterConfig;
import com.thienbao.pharmacymanagementgateway.service.JwtService;
import io.github.bucket4j.ConsumptionProbe;
import io.github.bucket4j.distributed.proxy.AsyncProxyManager;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.jspecify.annotations.NonNull;
import org.springframework.cloud.gateway.server.mvc.common.MvcUtils;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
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

	JwtService jwtService;
	Environment environment;

	public static final String BASE_ADDRESS = "http://localhost";

	@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
	@Getter
	@AllArgsConstructor
	private enum Port {
		AUTH(8080),
		CORE(8081),
		SALE(8082),
		REPORT(8083);

		int value;
	}

	@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
	@Getter
	@AllArgsConstructor
	private enum Service {
		AUTH("gateway.services.auth-url", BASE_ADDRESS + ":" + Port.AUTH.getValue()),
		CORE("gateway.services.core-url", BASE_ADDRESS + ":" + Port.CORE.getValue()),
		SALE("gateway.services.sale-url", BASE_ADDRESS + ":" + Port.SALE.getValue()),
		REPORT("gateway.services.report-url", BASE_ADDRESS + ":" + Port.REPORT.getValue());

		String propertyKey;
		String defaultUrl;
	}

	@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
	@Getter
	@AllArgsConstructor
	private enum Header {
		USER_ID("X-User-Id"),
		USERNAME("X-Username"),
		ROLE("X-Role");

		String value;
	}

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

	@NonNull
	private RouterFunction<ServerResponse> getServerResponseRouterFunction(Service service) {
		String name = service.name().toLowerCase(Locale.ROOT);
		return route(name)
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
				.build();
	}

	@SuppressWarnings("unchecked")
	private HandlerFilterFunction<ServerResponse, ServerResponse> rateLimitFilter(Service service) {
		return (request, next) -> {
			String remoteAddr = request.servletRequest().getRemoteAddr();
			if (!StringUtils.hasText(remoteAddr)) {
				return ServerResponse.status(HttpStatus.FORBIDDEN).build();
			}

			AsyncProxyManager<String> proxyManager = MvcUtils.getApplicationContext(request)
					.getBean(AsyncProxyManager.class);
			ConsumptionProbe probe = RateLimiterConfig.tryConsume(
					proxyManager,
					service + ":" + remoteAddr,
					RateLimiterConfig.DEFAULT_BUCKET_CONFIGURATION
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
				headers.set(Header.USERNAME.getValue(), jwtService.extractUsernameFromJwt(jwt));
				headers.set(Header.ROLE.getValue(), jwtService.extractRoleFromJwt(jwt));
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
