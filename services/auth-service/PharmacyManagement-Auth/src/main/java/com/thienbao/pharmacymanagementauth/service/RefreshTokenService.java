package com.thienbao.pharmacymanagementauth.service;

import com.thienbao.pharmacymanagementauth.entity.RefreshToken;
import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.repository.RefreshTokenRepository;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class RefreshTokenService {

	/**
	 * Repository
	 */

	RefreshTokenRepository refreshTokenRepository;

	@Transactional
	public void validateAndRevoke(String jti) {
		RefreshToken currentRefreshToken = refreshTokenRepository
				.findByJti(jti)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Refresh token not found")
				);

		if (Boolean.TRUE.equals(currentRefreshToken.getRevoked())) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Refresh token revoked");
		}
		if (currentRefreshToken.getExpiryDate().isBefore(Instant.now())) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Refresh token expired");
		}

		currentRefreshToken.setRevoked(true);
		refreshTokenRepository.save(currentRefreshToken);
	}

	@Transactional
	public void revokeByJti(String jti) {
		RefreshToken currentRefreshToken = findByJtiOrThrow(jti);
		currentRefreshToken.setRevoked(true);
		save(currentRefreshToken);
	}

	/**
	 * Action
	 */

	@Transactional
	public RefreshToken save(RefreshToken refreshToken) {
		return refreshTokenRepository.save(refreshToken);
	}

	/**
	 * Find
	 */

	@Transactional(readOnly = true)
	public RefreshToken findByJtiOrThrow(String jti) {
		return refreshTokenRepository
				.findByJti(jti)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "Refresh token not found")
				);
	}

	/**
	 * Validate
	 */

	@Transactional(readOnly = true)
	public boolean isRevoked(String jti) {
		return refreshTokenRepository
				.findByJti(jti)
				.map(RefreshToken::getRevoked)
				.orElse(true);
	}

	@Transactional(readOnly = true)
	public boolean isExpired(String jti) {
		return refreshTokenRepository
				.findByJti(jti)
				.map(item -> item.getExpiryDate().isBefore(Instant.now()))
				.orElse(true);
	}

	@Transactional(readOnly = true)
	public void throwIfIsRevoked(String jti) {
		if (isRevoked(jti)) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Refresh token revoked");
		}
	}

	@Transactional(readOnly = true)
	public void throwIfIsExpired(String jti) {
		if (isExpired(jti)) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "Refresh token expired");
		}
	}

}