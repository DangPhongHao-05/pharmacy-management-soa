package com.thienbao.pharmacymanagementgateway.service;

import com.thienbao.pharmacymanagementgateway.constant.JwtConstant;
import com.thienbao.pharmacymanagementgateway.constant.WarningConstant;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.security.core.Authentication;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.util.Objects;

@SuppressWarnings(value = {WarningConstant.UNUSED})
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class JwtService {

	JwtDecoder accessTokenDecoder;
	JwtDecoder refreshTokenDecoder;

	JwtConstant jwtConstant;

	// From Authentication

	public Jwt extractJwtFromAuthentication(Authentication authentication) {
		return ((JwtAuthenticationToken) authentication).getToken();
	}

	public String extractJtiFromAuthentication(Authentication authentication) {
		Jwt jwt = extractJwtFromAuthentication(authentication);
		return extractJtiFromJwt(jwt);
	}

	public Instant extractExpiryFromAuthentication(Authentication authentication) {
		Jwt jwt = extractJwtFromAuthentication(authentication);
		return extractExpiryFromJwt(jwt);
	}

	public Long extractUserIdFromAuthentication(Authentication authentication) {
		Jwt jwt = extractJwtFromAuthentication(authentication);
		return extractUserIdFromJwt(jwt);
	}

	public String extractUsernameFromAuthentication(Authentication authentication) {
		Jwt jwt = extractJwtFromAuthentication(authentication);
		return extractUsernameFromJwt(jwt);
	}

	// From Raw Access Token

	public Jwt extractJwtFromAccessToken(String rawAccessToken) {
		return accessTokenDecoder.decode(rawAccessToken);
	}

	public String extractJtiFromAccessToken(String rawAccessToken) {
		Jwt jwt = extractJwtFromAccessToken(rawAccessToken);
		return extractJtiFromJwt(jwt);
	}

	public Instant extractExpiryFromAccessToken(String rawAccessToken) {
		Jwt jwt = extractJwtFromAccessToken(rawAccessToken);
		return extractExpiryFromJwt(jwt);
	}

	public Long extractUserIdFromAccessToken(String rawAccessToken) {
		Jwt jwt = extractJwtFromAccessToken(rawAccessToken);
		return extractUserIdFromJwt(jwt);
	}

	public String extractUsernameFromAccessToken(String rawAccessToken) {
		Jwt jwt = extractJwtFromAccessToken(rawAccessToken);
		return extractUsernameFromJwt(jwt);
	}

	// From Raw Refresh Token

	public Jwt extractJwtFromRefreshToken(String rawRefreshToken) {
		return refreshTokenDecoder.decode(rawRefreshToken);
	}

	public String extractJtiFromRefreshToken(String rawRefreshToken) {
		Jwt jwt = extractJwtFromRefreshToken(rawRefreshToken);
		return extractJtiFromJwt(jwt);
	}

	public Instant extractExpiryFromRefreshToken(String rawRefreshToken) {
		Jwt jwt = extractJwtFromRefreshToken(rawRefreshToken);
		return extractExpiryFromJwt(jwt);
	}

	public Long extractUserIdFromRefreshToken(String rawRefreshToken) {
		Jwt jwt = extractJwtFromRefreshToken(rawRefreshToken);
		return extractUserIdFromJwt(jwt);
	}

	public String extractUsernameFromRefreshToken(String rawRefreshToken) {
		Jwt jwt = extractJwtFromRefreshToken(rawRefreshToken);
		return extractUsernameFromJwt(jwt);
	}

	public String extractRoleFromRefreshToken(String rawRefreshToken) {
		Jwt jwt = extractJwtFromRefreshToken(rawRefreshToken);
		return extractRoleFromJwt(jwt);
	}

	// From JWT

	public String extractTokenFromJwt(Jwt jwt) {
		return jwt.getTokenValue();
	}

	public String extractJtiFromJwt(Jwt jwt) {
		return jwt.getId();
	}

	public Instant extractExpiryFromJwt(Jwt jwt) {
		return jwt.getExpiresAt();
	}

	public Long extractUserIdFromJwt(Jwt jwt) {
		return Long.valueOf(Objects.requireNonNull(jwt.getSubject()));
	}

	public String extractUsernameFromJwt(Jwt jwt) {
		return Objects.requireNonNull(jwt.getClaim("username")).toString();
	}

	public String extractRoleFromJwt(Jwt jwt) {
		return Objects.requireNonNull(jwt.getClaim("role")).toString();
	}

	public static String extractTypeFromJwt(Jwt jwt) {
		return Objects.requireNonNull(jwt.getClaim("type")).toString();
	}

}
