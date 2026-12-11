//package com.thienbao.pharmacymanagementgateway.filter;
//
//import com.fasterxml.jackson.databind.ObjectMapper;
//import com.fasterxml.jackson.databind.json.JsonMapper;
//import com.fasterxml.jackson.datatype.jsr310.JavaTimeModule;
//import com.thienbao.pharmacymanagementgateway.config.RateLimiterConfig;
//import com.thienbao.pharmacymanagementgateway.dto.ResponseDTO;
//import io.github.bucket4j.ConsumptionProbe;
//import io.github.bucket4j.distributed.proxy.AsyncProxyManager;
//import jakarta.servlet.FilterChain;
//import jakarta.servlet.ServletException;
//import jakarta.servlet.http.HttpServletRequest;
//import jakarta.servlet.http.HttpServletResponse;
//import lombok.AccessLevel;
//import lombok.RequiredArgsConstructor;
//import lombok.experimental.FieldDefaults;
//import org.jspecify.annotations.NonNull;
//import org.springframework.core.Ordered;
//import org.springframework.core.annotation.Order;
//import org.springframework.http.HttpStatus;
//import org.springframework.stereotype.Component;
//import org.springframework.util.StringUtils;
//import org.springframework.web.filter.OncePerRequestFilter;
//
//import java.io.IOException;
//
//@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
//@RequiredArgsConstructor
//@Order(Ordered.HIGHEST_PRECEDENCE + 1)
//@Component
//public class AuthRateLimitFilter extends OncePerRequestFilter {
//
//	private static final String AUTH_PATH_PREFIX = "/api/auth";
//	private static final String KEY_PREFIX = "AUTH:";
//
//	private static final ObjectMapper OBJECT_MAPPER = JsonMapper.builder()
//			.addModule(new JavaTimeModule())
//			.build();
//
//	AsyncProxyManager<String> rateLimitProxyManager;
//
//	@Override
//	protected boolean shouldNotFilter(@NonNull HttpServletRequest request) {
//		String path = extractNormalizedPath(request);
//		return !AUTH_PATH_PREFIX.equals(path) && !path.startsWith(AUTH_PATH_PREFIX + "/");
//	}
//
//	@Override
//	protected void doFilterInternal(
//			@NonNull HttpServletRequest request,
//			@NonNull HttpServletResponse response,
//			@NonNull FilterChain filterChain
//	) throws ServletException, IOException {
//		String remoteAddr = request.getRemoteAddr();
//		if (!StringUtils.hasText(remoteAddr)) {
//			response.sendError(HttpStatus.FORBIDDEN.value());
//			return;
//		}
//
//		ConsumptionProbe probe = RateLimiterConfig.tryConsume(
//				rateLimitProxyManager,
//				KEY_PREFIX + remoteAddr,
//				RateLimiterConfig.DEFAULT_BUCKET_CONFIGURATION
//		);
//		response.setHeader(
//				RateLimiterConfig.RATE_LIMIT_REMAINING_HEADER,
//				String.valueOf(probe.getRemainingTokens())
//		);
//
//		if (probe.isConsumed()) {
//			filterChain.doFilter(request, response);
//			return;
//		}
//
//		writeTooManyRequestsResponse(response, probe);
//	}
//
//	private String extractNormalizedPath(HttpServletRequest request) {
//		String contextPath = request.getContextPath();
//		String path = request.getRequestURI();
//		if (StringUtils.hasText(contextPath) && path.startsWith(contextPath)) {
//			return path.substring(contextPath.length());
//		}
//		return path;
//	}
//
//	private void writeTooManyRequestsResponse(
//			HttpServletResponse response,
//			ConsumptionProbe probe
//	) throws IOException {
//		response.setStatus(HttpStatus.TOO_MANY_REQUESTS.value());
//		response.setHeader(
//				RateLimiterConfig.RETRY_AFTER_HEADER,
//				String.valueOf(RateLimiterConfig.calculateRetryAfterSeconds(probe))
//		);
//		response.setContentType("application/json;charset=UTF-8");
//		response.setCharacterEncoding("UTF-8");
//
//		ResponseDTO<?> responseDTO = ResponseDTO.fail(
//				HttpStatus.TOO_MANY_REQUESTS.value(),
//				"Too many requests"
//		);
//
//		response.getWriter().write(OBJECT_MAPPER.writeValueAsString(responseDTO));
//	}
//
//}
