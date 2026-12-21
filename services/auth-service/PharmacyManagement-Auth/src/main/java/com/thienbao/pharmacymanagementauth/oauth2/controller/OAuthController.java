package com.thienbao.pharmacymanagementauth.oauth2.controller;

import com.thienbao.pharmacymanagementauth.constant.ClientConstant;
import com.thienbao.pharmacymanagementauth.constant.WarningConstant;
import com.thienbao.pharmacymanagementauth.dto.ResponseDTO;
import com.thienbao.pharmacymanagementauth.dto.signin.SignInResponseDto;
import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.oauth2.dto.ExchangeOAuthAuthorizationCodeRequest;
import com.thienbao.pharmacymanagementauth.oauth2.entity.OAuthAuthorization;
import com.thienbao.pharmacymanagementauth.oauth2.factory.OAuthFactory;
import com.thienbao.pharmacymanagementauth.oauth2.service.GoogleOAuthService;
import com.thienbao.pharmacymanagementauth.oauth2.service.MezonOAuthService;
import com.thienbao.pharmacymanagementauth.oauth2.service.OAuthAuthorizationService;
import com.thienbao.pharmacymanagementauth.oauth2.strategy.OAuthStrategy;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.util.Assert;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.UUID;

@SuppressWarnings({WarningConstant.SPELL_CHECKING_INSPECTION})
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@RequestMapping("/api/auth/{provider}")
@RestController
public class OAuthController {

	OAuthFactory oAuthFactory;
	OAuthAuthorizationService oAuthAuthorizationService;
	GoogleOAuthService googleOAuthService;
	MezonOAuthService mezonOAuthService;

	private String resolveSafeRedirectOrigin(String state) {
		String fallbackOrigin = ClientConstant.ALLOWED_ORIGIN_LIST.get(0);
		if (state == null || state.isBlank()) {
			return fallbackOrigin;
		}
		String trimmed = state.trim().replaceAll("/+$", "");
		if (ClientConstant.ALLOWED_ORIGIN_LIST.contains(trimmed)) {
			return trimmed;
		}
		try {
			URI uri = URI.create(trimmed);
			String scheme = uri.getScheme();
			String host = uri.getHost();
			if (("http".equalsIgnoreCase(scheme) || "https".equalsIgnoreCase(scheme))
					&& host != null
					&& ("localhost".equalsIgnoreCase(host) || "127.0.0.1".equals(host))) {
				return uri.getPort() > 0
						? scheme + "://" + host + ":" + uri.getPort()
						: scheme + "://" + host;
			}
		} catch (IllegalArgumentException ignored) {
			// Fall back to default origin
		}
		return fallbackOrigin;
	}

	@PostMapping("/signin")
	public void signin(
			@PathVariable String provider,
			HttpServletRequest request,
			HttpServletResponse response
	) throws IOException {
		OAuthStrategy strategy = oAuthFactory.getStrategy(provider);

		String origin = request.getHeader("Origin");

		String url = strategy.getAuthUrl(origin);

		response.sendRedirect(url);
	}

	@GetMapping("/callback")
	public void callback(
			@PathVariable String provider,
			@RequestParam("code") String code,
			/* Client URL */
			@RequestParam(value = "state", required = false) String state,
			HttpServletResponse response
	) {
		OAuthStrategy strategy = oAuthFactory.getStrategy(provider);
		String safeOrigin = resolveSafeRedirectOrigin(state);

		SignInResponseDto signInResponseDto;

		String clientRedirectUrl;

		try {
			String accessToken = null;

			if (OAuthStrategy.MEZON.equals(strategy.getName())) {
				accessToken = mezonOAuthService.exchangeCodeForToken(code, safeOrigin);
			}
			if (OAuthStrategy.GOOGLE.equals(strategy.getName())) {
				accessToken = googleOAuthService.exchangeCodeForToken(code);
			}

			signInResponseDto = strategy.auth(accessToken);
			String oauthAuthorizationCode = UUID.randomUUID().toString();

			Assert.notNull(signInResponseDto, "Internal server error");

			OAuthAuthorization oAuthAuthorization = oAuthAuthorizationService.create(
					oauthAuthorizationCode,
					safeOrigin,
					provider,
					signInResponseDto.getAccessToken(),
					signInResponseDto.getRefreshToken()
			);

			clientRedirectUrl =
					safeOrigin
							+ "/oauth2-signin-redirect?authorization-code="
							+ URLEncoder.encode(oAuthAuthorization.getCode(), StandardCharsets.UTF_8)
							+ "&provider="
							+ URLEncoder.encode(provider, StandardCharsets.UTF_8);
		} catch (Exception e) {
			String errMsg = e.getMessage() != null ? e.getMessage() : "Authentication failed";
			clientRedirectUrl =
					safeOrigin
							+ "/oauth2-signin-redirect?error-message="
							+ URLEncoder.encode(errMsg, StandardCharsets.UTF_8);
		}

		try {
			response.sendRedirect(clientRedirectUrl);
		} catch (IOException ie) {
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Internal server error");
		}
	}

	@PostMapping("/exchange")
	public ResponseDTO<SignInResponseDto> exchange(
			HttpServletRequest httpServletRequest,
			@PathVariable String provider,
			@RequestBody ExchangeOAuthAuthorizationCodeRequest request
	) {
		OAuthStrategy oAuthStrategy = oAuthFactory.getStrategy(provider);

		String origin = httpServletRequest.getHeader("Origin");

		OAuthAuthorization oAuthAuthorization = oAuthAuthorizationService.exchange(origin, oAuthStrategy.getName(), request);
		SignInResponseDto response = SignInResponseDto.builder()
				.accessToken(oAuthAuthorization.getAccessToken())
				.refreshToken(oAuthAuthorization.getRefreshToken())
				.build();

		return ResponseDTO.ok(
				"Exchange oauth authorization code successful",
				response
		);
	}

}
