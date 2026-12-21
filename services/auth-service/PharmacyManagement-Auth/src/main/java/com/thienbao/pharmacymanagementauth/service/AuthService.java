package com.thienbao.pharmacymanagementauth.service;

import com.thienbao.pharmacymanagementauth.constant.WarningConstant;
import com.thienbao.pharmacymanagementauth.dto.changepassword.ChangePasswordRequestDto;
import com.thienbao.pharmacymanagementauth.dto.request.SignUpRequestDto;
import com.thienbao.pharmacymanagementauth.dto.request.SignUpResponseDto;
import com.thienbao.pharmacymanagementauth.dto.response.UserResponseDto;
import com.thienbao.pharmacymanagementauth.dto.signin.SignInRequestDto;
import com.thienbao.pharmacymanagementauth.dto.signin.SignInResponseDto;
import com.thienbao.pharmacymanagementauth.dto.signout.SignOutResponseDto;
import com.thienbao.pharmacymanagementauth.entity.InvalidatedAccessToken;
import com.thienbao.pharmacymanagementauth.entity.RefreshToken;
import com.thienbao.pharmacymanagementauth.entity.User;
import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.mapper.UserMapper;
import com.thienbao.pharmacymanagementauth.oauth2.entity.GoogleUser;
import com.thienbao.pharmacymanagementauth.oauth2.entity.MezonUser;
import com.thienbao.pharmacymanagementauth.oauth2.entity.OAuthUser;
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

@Slf4j
@SuppressWarnings({WarningConstant.SPELL_CHECKING_INSPECTION})
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class AuthService {

	AuthenticationManager authenticationManager;
	InvalidatedAccessTokenService invalidatedAccessTokenService;
	RefreshTokenService refreshTokenService;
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

		return signIn(user.getId(), user.getUsername());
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

		String role = user.getRole().name();
		String accessToken = jwtService.generateAccessToken(userId, username, role);
		String refreshToken = jwtService.generateRefreshToken(userId, username, role);

		refreshTokenService.save(
				RefreshToken.builder()
						.jti(jwtService.extractJtiFromRefreshToken(refreshToken))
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

		return authentication;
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
		refreshTokenService.validateAndRevoke(jti);

		Long userId = jwtService.extractUserIdFromJwt(refreshJwt);
		User user = userService.findByUserIdOrThrow(userId);
		if (user.getStatus() != User.Status.ACTIVE) {
			throw new GlobalException(GlobalException.Type.FORBIDDEN, "User account is locked");
		}

		String username = jwtService.extractUsernameFromJwt(refreshJwt);
		String role = user.getRole().name();

		String newAccessToken = jwtService.generateAccessToken(userId, username, role);
		String newRefreshToken = jwtService.generateRefreshToken(userId, username, role);

		RefreshToken refreshToken = RefreshToken.builder()
				.jti(jwtService.extractJtiFromRefreshToken(newRefreshToken))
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
