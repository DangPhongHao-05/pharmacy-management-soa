package com.thienbao.pharmacymanagementauth.service;

import com.thienbao.pharmacymanagementauth.constant.WarningConstant;
import com.thienbao.pharmacymanagementauth.dto.changepassword.ChangePasswordRequestDto;
import com.thienbao.pharmacymanagementauth.dto.request.ResendTwoFactorSignInRequestDto;
import com.thienbao.pharmacymanagementauth.dto.request.SignUpRequestDto;
import com.thienbao.pharmacymanagementauth.dto.request.SignUpResponseDto;
import com.thienbao.pharmacymanagementauth.dto.request.VerifyTwoFactorSignInRequestDto;
import com.thienbao.pharmacymanagementauth.dto.response.UserResponseDto;
import com.thienbao.pharmacymanagementauth.dto.response.UserSessionResponseDto;
import com.thienbao.pharmacymanagementauth.dto.signin.SignInRequestDto;
import com.thienbao.pharmacymanagementauth.dto.signin.SignInResponseDto;
import com.thienbao.pharmacymanagementauth.dto.signout.SignOutResponseDto;
import com.thienbao.pharmacymanagementauth.entity.EmailVerification;
import com.thienbao.pharmacymanagementauth.entity.InvalidatedAccessToken;
import com.thienbao.pharmacymanagementauth.entity.RefreshToken;
import com.thienbao.pharmacymanagementauth.entity.User;
import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.mapper.UserMapper;
import com.thienbao.pharmacymanagementauth.oauth2.entity.GoogleUser;
import com.thienbao.pharmacymanagementauth.oauth2.entity.MezonUser;
import com.thienbao.pharmacymanagementauth.oauth2.entity.OAuthUser;
import com.thienbao.pharmacymanagementauth.util.ClientInfoUtils;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;

@Slf4j
@SuppressWarnings({WarningConstant.SPELL_CHECKING_INSPECTION})
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class AuthService {

	AuthenticationManager authenticationManager;
	InvalidatedAccessTokenService invalidatedAccessTokenService;
	RefreshTokenService refreshTokenService;
	EmailVerificationService emailVerificationService;
	UserService userService;
	UserMapper userMapper;
	JwtService jwtService;

	/**
	 * SignIn
	 */

	@Transactional
	public SignInResponseDto signInInternal(SignInRequestDto request) {
		authenticate(request.getUsername(), request.getPassword());

		User user = userService.findByUsernameOrThrow(request.getUsername());
		if (user.getStatus() != User.Status.ACTIVE) {
			throw new GlobalException(GlobalException.Type.FORBIDDEN, "User account is locked");
		}

		if (Boolean.TRUE.equals(user.getTwoFactorEnabled())) {
			return initiateTwoFactorChallenge(user);
		}

		return signIn(user.getId(), user.getUsername());
	}

	private SignInResponseDto initiateTwoFactorChallenge(User user) {
		EmailVerification verification = emailVerificationService.createAndSendTwoFactorCode(user);
		String challengeToken = jwtService.generateTwoFactorChallengeToken(
				user.getId(),
				user.getUsername(),
				verification.getId()
		);
		return SignInResponseDto.builder()
				.requiresTwoFactor(true)
				.challengeToken(challengeToken)
				.maskedEmail(maskEmail(user.getEmail()))
				.build();
	}

	@Transactional
	public SignInResponseDto verifyTwoFactorSignIn(VerifyTwoFactorSignInRequestDto request) {
		if (request == null || request.getChallengeToken() == null || request.getChallengeToken().isBlank()) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Phiên xác thực 2 yếu tố không hợp lệ");
		}
		Jwt jwt = decodeTwoFactorToken(request.getChallengeToken().trim());
		Long userId = jwtService.extractUserIdFromJwt(jwt);
		Long verificationId = parseVerificationId(jwtService.extractJtiFromJwt(jwt));

		emailVerificationService.verifyTwoFactorCode(userId, verificationId, request.getCode());

		User user = userService.findByIdOrThrow(userId);
		return signIn(user.getId(), user.getUsername());
	}

	@Transactional
	public SignInResponseDto resendTwoFactorSignIn(ResendTwoFactorSignInRequestDto request) {
		if (request == null || request.getChallengeToken() == null || request.getChallengeToken().isBlank()) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Phiên xác thực 2 yếu tố không hợp lệ");
		}
		Jwt jwt = decodeTwoFactorToken(request.getChallengeToken().trim());
		Long userId = jwtService.extractUserIdFromJwt(jwt);
		Long verificationId = parseVerificationId(jwtService.extractJtiFromJwt(jwt));

		User user = userService.findByIdOrThrow(userId);
		if (user.getStatus() != User.Status.ACTIVE) {
			throw new GlobalException(GlobalException.Type.FORBIDDEN, "User account is locked");
		}
		if (!Boolean.TRUE.equals(user.getTwoFactorEnabled())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản chưa bật xác thực 2 yếu tố");
		}

		emailVerificationService.invalidateChallenge(userId, verificationId);
		return initiateTwoFactorChallenge(user);
	}

	private Jwt decodeTwoFactorToken(String rawToken) {
		try {
			return jwtService.extractJwtFromTwoFactorToken(rawToken);
		} catch (JwtException e) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Phiên xác thực 2 yếu tố không hợp lệ hoặc đã hết hạn", e);
		}
	}

	private Long parseVerificationId(String jti) {
		try {
			if (jti == null || jti.isBlank()) {
				throw new NumberFormatException("Empty jti");
			}
			return Long.valueOf(jti.trim());
		} catch (NumberFormatException e) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Phiên xác thực 2 yếu tố không hợp lệ", e);
		}
	}

	private String maskEmail(String email) {
		if (email == null || !email.contains("@")) {
			return "";
		}
		int atIndex = email.indexOf('@');
		String local = email.substring(0, atIndex);
		String domain = email.substring(atIndex);
		if (local.length() <= 1) {
			return local + "***" + domain;
		}
		if (local.length() == 2) {
			return local.substring(0, 1) + "***" + domain;
		}
		return local.substring(0, 2) + "***" + domain;
	}

	private void authenticate(String username, String password) {
		UsernamePasswordAuthenticationToken usernamePasswordAuthenticationToken
				= new UsernamePasswordAuthenticationToken(username, password);
		authenticationManager.authenticate(usernamePasswordAuthenticationToken);
	}

	@Transactional
	public SignInResponseDto signInGoogle(GoogleUser googleUser) {
		return signInOAuth(googleUser);
	}

	@Transactional
	public SignInResponseDto signInMezon(MezonUser mezonUser) {
		return signInOAuth(mezonUser);
	}

	private SignInResponseDto signInOAuth(OAuthUser oAuthUser) {
		SignUpRequestDto signUpRequest = SignUpRequestDto.builder()
				.provider(oAuthUser.getProvider())
				.providerId(oAuthUser.getSub())
				.username(oAuthUser.getCustomUsername())
				.displayName(oAuthUser.getDisplayName())
				.avatarUrl(oAuthUser.getAvatarUrl())
				.email(oAuthUser.getEmail())
				.build();

		return signIn(signUpRequest);
	}

	private SignInResponseDto signIn(SignUpRequestDto signUpRequest) {
		SignUpResponseDto signUpResponseDto = signUpOAuth(signUpRequest);

		return signIn(signUpResponseDto.getUserId(), signUpResponseDto.getUsername());
	}

	private SignInResponseDto signIn(
			Long userId,
			String username
	) {
		User user = userService.findByIdOrThrow(userId);
		if (user.getStatus() != User.Status.ACTIVE) {
			throw new GlobalException(GlobalException.Type.FORBIDDEN, "User account is locked");
		}

		String sessionId = UUID.randomUUID().toString();
		Instant now = Instant.now();
		String userAgent = ClientInfoUtils.extractUserAgent();
		String ipAddress = ClientInfoUtils.extractIpAddress();
		String deviceName = ClientInfoUtils.resolveDeviceName(userAgent);

		String role = user.getRole().name();
		String accessToken = jwtService.generateAccessToken(userId, username, role, sessionId);
		String refreshToken = jwtService.generateRefreshToken(userId, username, role, sessionId);

		refreshTokenService.save(
				RefreshToken.builder()
						.jti(jwtService.extractJtiFromRefreshToken(refreshToken))
						.userId(userId)
						.sessionId(sessionId)
						.deviceName(deviceName)
						.userAgent(userAgent)
						.ipAddress(ipAddress)
						.createdAt(now)
						.lastActiveAt(now)
						.expiryDate(jwtService.extractExpiryFromRefreshToken(refreshToken))
						.build()
		);

		return SignInResponseDto.builder()
				.accessToken(accessToken)
				.refreshToken(refreshToken)
				.build();
	}

	private SignUpResponseDto signUpOAuth(SignUpRequestDto request) {
		if (userService.existsByProviderId(request.getProviderId())) {
			User currentUser = userService.findByProviderIdOrThrow(request.getProviderId());

			return SignUpResponseDto.builder()
					.userId(currentUser.getId())
					.username(currentUser.getUsername())
					.build();
		}

		return signUp(request);
	}

	@Transactional
	public SignUpResponseDto signUpInternal(SignUpRequestDto request) {
		request.setProvider(User.Provider.INTERNAL);
		request.setProviderId(null);
		return signUp(request);
	}

	private SignUpResponseDto signUp(SignUpRequestDto request) {
		User newUser = userService.createUser(request);

		return SignUpResponseDto.builder()
				.userId(newUser.getId())
				.username(newUser.getUsername())
				.build();
	}

	@Transactional
	public SignOutResponseDto signOut(
			Authentication authentication,
			String rawRefreshToken
	) {
		Jwt refreshTokenJwt = null;
		if (rawRefreshToken != null && !rawRefreshToken.isBlank()) {
			try {
				refreshTokenJwt = jwtService.extractJwtFromRefreshToken(rawRefreshToken);
				refreshTokenService.revokeByJti(jwtService.extractJtiFromJwt(refreshTokenJwt));
			} catch (JwtException | GlobalException e) {
				log.warn("Ignoring invalid or already revoked refresh token during sign-out: {}", e.getMessage());
			}
		}

		Jwt accessTokenJwt = jwtService.extractJwtFromAuthentication(authentication);
		String accessJti = jwtService.extractJtiFromJwt(accessTokenJwt);
		Long userId = jwtService.extractUserIdFromJwt(accessTokenJwt);
		String sessionId = jwtService.extractSessionIdFromJwt(accessTokenJwt);
		refreshTokenService.revokeBySessionIdIfPresent(userId, sessionId);

		if (!invalidatedAccessTokenService.isInvalidated(accessJti)) {
			InvalidatedAccessToken newInvalidatedAccessToken = InvalidatedAccessToken.builder()
					.jti(accessJti)
					.expiryDate(jwtService.extractExpiryFromJwt(accessTokenJwt))
					.build();
			invalidatedAccessTokenService.save(newInvalidatedAccessToken);
		}

		if (refreshTokenJwt == null) {
			return SignOutResponseDto.builder()
					.signedOutAccessToken(jwtService.extractTokenFromJwt(accessTokenJwt))
					.build();
		}
		return SignOutResponseDto.builder()
				.signedOutAccessToken(jwtService.extractTokenFromJwt(accessTokenJwt))
				.signedOutRefreshToken(jwtService.extractTokenFromJwt(refreshTokenJwt))
				.build();
	}

	private Authentication requireJwtAuthentication() {
		Authentication authentication = SecurityContextHolder.getContext().getAuthentication();

		if (!(authentication instanceof JwtAuthenticationToken)) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Unauthorized");
		}
		return authentication;
	}

	public Authentication getAuthentication() {
		Authentication authentication = requireJwtAuthentication();
		String jti = jwtService.extractJtiFromAuthentication(authentication);
		if (invalidatedAccessTokenService.isInvalidated(jti)) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Unauthorized");
		}
		Jwt jwt = jwtService.extractJwtFromAuthentication(authentication);
		String sessionId = jwtService.extractSessionIdFromJwt(jwt);
		if (sessionId != null && !sessionId.isBlank()) {
			Long userId = jwtService.extractUserIdFromJwt(jwt);
			if (!refreshTokenService.hasActiveSession(userId, sessionId)) {
				throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Phiên đăng nhập đã bị thu hồi");
			}
		}

		return authentication;
	}

	@Transactional(readOnly = true)
	public List<UserSessionResponseDto> getActiveSessions(Authentication authentication) {
		Jwt jwt = jwtService.extractJwtFromAuthentication(authentication);
		Long userId = jwtService.extractUserIdFromJwt(jwt);
		String currentSessionId = jwtService.extractSessionIdFromJwt(jwt);

		List<RefreshToken> activeTokens = refreshTokenService.findActiveSessionsByUserId(userId);
		Set<String> seenSessions = new LinkedHashSet<>();
		List<UserSessionResponseDto> sessions = new ArrayList<>();

		for (RefreshToken token : activeTokens) {
			String sessionId = token.getSessionId() != null && !token.getSessionId().isBlank()
					? token.getSessionId()
					: token.getJti();
			if (!seenSessions.add(sessionId)) {
				continue;
			}
			sessions.add(UserSessionResponseDto.builder()
					.sessionId(sessionId)
					.deviceName(token.getDeviceName() != null && !token.getDeviceName().isBlank()
							? token.getDeviceName()
							: "Thiết bị không xác định")
					.ipAddress(token.getIpAddress() != null && !token.getIpAddress().isBlank()
							? token.getIpAddress()
							: "Không xác định")
					.userAgent(token.getUserAgent())
					.createdAt(token.getCreatedAt())
					.lastActiveAt(token.getLastActiveAt() != null ? token.getLastActiveAt() : token.getCreatedAt())
					.expiresAt(token.getExpiryDate())
					.current(currentSessionId != null && currentSessionId.equals(token.getSessionId()))
					.build());
		}

		return sessions;
	}

	@Transactional
	public void revokeSession(Authentication authentication, String sessionId) {
		if (sessionId == null || sessionId.isBlank()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã phiên không hợp lệ");
		}
		Jwt accessTokenJwt = jwtService.extractJwtFromAuthentication(authentication);
		Long userId = jwtService.extractUserIdFromJwt(accessTokenJwt);
		String currentSessionId = jwtService.extractSessionIdFromJwt(accessTokenJwt);
		String targetSessionId = sessionId.trim();

		refreshTokenService.revokeSession(userId, targetSessionId);

		if (targetSessionId.equals(currentSessionId)) {
			String accessJti = jwtService.extractJtiFromJwt(accessTokenJwt);
			if (!invalidatedAccessTokenService.isInvalidated(accessJti)) {
				invalidatedAccessTokenService.save(
						InvalidatedAccessToken.builder()
								.jti(accessJti)
								.expiryDate(jwtService.extractExpiryFromJwt(accessTokenJwt))
								.build()
				);
			}
		}
	}

	@Transactional
	public int revokeOtherSessions(Authentication authentication) {
		Jwt accessTokenJwt = jwtService.extractJwtFromAuthentication(authentication);
		Long userId = jwtService.extractUserIdFromJwt(accessTokenJwt);
		String currentSessionId = jwtService.extractSessionIdFromJwt(accessTokenJwt);
		return refreshTokenService.revokeOtherSessions(userId, currentSessionId);
	}

	/**
	 * Extracts the verified JWT authentication from SecurityContext without repeating the JTI
	 * blacklist query when {@code @PreAuthorize("@TokenSecurity.isValid()")} has already executed.
	 */
	public Authentication getAuthenticatedAuthentication() {
		return requireJwtAuthentication();
	}

	public Long getAuthenticatedUserId() {
		return jwtService.extractUserIdFromAuthentication(requireJwtAuthentication());
	}

	@Transactional(readOnly = true)
	public UserResponseDto getCurrentUser(Authentication authentication) {
		Long userId = jwtService.extractUserIdFromAuthentication(authentication);
		User user = userService.findByUserIdOrThrow(userId);
		return userMapper.toUserResponseDto(user);
	}

	@Transactional
	public SignInResponseDto refresh(String rawRefreshToken) {
		if (rawRefreshToken == null || rawRefreshToken.isBlank()) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Refresh token is required");
		}

		Jwt refreshJwt;
		try {
			refreshJwt = jwtService.extractJwtFromRefreshToken(rawRefreshToken.trim());
		} catch (JwtException e) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Invalid or expired refresh token", e);
		}

		String jti = jwtService.extractJtiFromJwt(refreshJwt);
		RefreshToken oldToken = refreshTokenService.validateAndRevoke(jti);

		Long userId = jwtService.extractUserIdFromJwt(refreshJwt);
		User user = userService.findByUserIdOrThrow(userId);
		if (user.getStatus() != User.Status.ACTIVE) {
			throw new GlobalException(GlobalException.Type.FORBIDDEN, "User account is locked");
		}

		String sessionId = oldToken.getSessionId() != null && !oldToken.getSessionId().isBlank()
				? oldToken.getSessionId()
				: jwtService.extractSessionIdFromJwt(refreshJwt);
		if (sessionId == null || sessionId.isBlank()) {
			sessionId = UUID.randomUUID().toString();
		}
		Instant now = Instant.now();
		Instant createdAt = oldToken.getCreatedAt() != null ? oldToken.getCreatedAt() : now;
		String userAgent = ClientInfoUtils.extractUserAgent();
		String ipAddress = ClientInfoUtils.extractIpAddress();
		String deviceName = ClientInfoUtils.resolveDeviceName(userAgent);

		String username = jwtService.extractUsernameFromJwt(refreshJwt);
		String role = user.getRole().name();

		String newAccessToken = jwtService.generateAccessToken(userId, username, role, sessionId);
		String newRefreshToken = jwtService.generateRefreshToken(userId, username, role, sessionId);

		RefreshToken refreshToken = RefreshToken.builder()
				.jti(jwtService.extractJtiFromRefreshToken(newRefreshToken))
				.userId(userId)
				.sessionId(sessionId)
				.deviceName(deviceName)
				.userAgent(userAgent)
				.ipAddress(ipAddress)
				.createdAt(createdAt)
				.lastActiveAt(now)
				.expiryDate(jwtService.extractExpiryFromRefreshToken(newRefreshToken))
				.build();

		refreshTokenService.save(refreshToken);

		return SignInResponseDto.builder()
				.accessToken(newAccessToken)
				.refreshToken(newRefreshToken)
				.build();
	}

	@Transactional
	public void changePassword(Authentication authentication, ChangePasswordRequestDto request) {
		String username = jwtService.extractUsernameFromAuthentication(authentication);
		User user = userService.findByUsernameOrThrow(username);

		if (user.getPasswordHash() == null) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản đăng nhập qua " + user.getProvider() + " không sử dụng mật khẩu");
		}

		if (request.getNewPassword() == null || request.getNewPassword().trim().length() < 6) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mật khẩu mới phải có ít nhất 6 ký tự");
		}

		try {
			authenticate(username, request.getOldPassword());
		} catch (AuthenticationException e) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mật khẩu cũ không chính xác");
		}

		userService.updatePassword(username, request.getNewPassword());
	}

}
