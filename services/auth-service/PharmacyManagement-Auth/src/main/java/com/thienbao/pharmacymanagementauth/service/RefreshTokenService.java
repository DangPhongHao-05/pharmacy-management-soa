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
import java.util.HashSet;
import java.util.List;
import java.util.Set;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class RefreshTokenService {

	/**
	 * Repository
	 */

	RefreshTokenRepository refreshTokenRepository;

	@Transactional
	public RefreshToken validateAndRevoke(String jti) {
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
		return refreshTokenRepository.save(currentRefreshToken);
	}

	@Transactional
	public void revokeByJti(String jti) {
		RefreshToken currentRefreshToken = findByJtiOrThrow(jti);
		currentRefreshToken.setRevoked(true);
		save(currentRefreshToken);
	}

	@Transactional(readOnly = true)
	public List<RefreshToken> findActiveSessionsByUserId(Long userId) {
		return refreshTokenRepository
				.findAllByUserIdAndRevokedFalseAndExpiryDateAfterOrderByLastActiveAtDesc(
						userId,
						Instant.now()
				);
	}

	@Transactional(readOnly = true)
	public boolean hasActiveSession(Long userId, String sessionId) {
		if (userId == null || sessionId == null || sessionId.isBlank()) {
			return false;
		}
		return refreshTokenRepository.existsByUserIdAndSessionIdAndRevokedFalseAndExpiryDateAfter(
				userId,
				sessionId,
				Instant.now()
		);
	}

	@Transactional
	public void revokeBySessionIdIfPresent(Long userId, String sessionId) {
		if (userId == null || sessionId == null || sessionId.isBlank()) {
			return;
		}
		List<RefreshToken> activeTokens = refreshTokenRepository
				.findAllByUserIdAndSessionIdAndRevokedFalse(userId, sessionId);
		if (activeTokens.isEmpty()) {
			return;
		}
		for (RefreshToken token : activeTokens) {
			token.setRevoked(true);
		}
		refreshTokenRepository.saveAll(activeTokens);
	}

	@Transactional
	public int revokeSession(Long userId, String sessionId) {
		List<RefreshToken> activeTokens = refreshTokenRepository
				.findAllByUserIdAndSessionIdAndRevokedFalse(userId, sessionId);
		if (activeTokens.isEmpty()) {
			throw new GlobalException(GlobalException.Type.NOT_FOUND, "Không tìm thấy phiên đăng nhập đang hoạt động");
		}
		for (RefreshToken token : activeTokens) {
			token.setRevoked(true);
		}
		refreshTokenRepository.saveAll(activeTokens);
		return activeTokens.size();
	}

	@Transactional
	public int revokeOtherSessions(Long userId, String currentSessionId) {
		List<RefreshToken> activeTokens = refreshTokenRepository
				.findAllByUserIdAndRevokedFalseAndExpiryDateAfter(userId, Instant.now());
		Set<String> revokedSessions = new HashSet<>();
		List<RefreshToken> toRevoke = activeTokens.stream()
				.filter(token -> currentSessionId == null || currentSessionId.isBlank()
						|| !currentSessionId.equals(token.getSessionId()))
				.toList();
		if (toRevoke.isEmpty()) {
			return 0;
		}
		for (RefreshToken token : toRevoke) {
			token.setRevoked(true);
			revokedSessions.add(token.getSessionId() != null ? token.getSessionId() : token.getJti());
		}
		refreshTokenRepository.saveAll(toRevoke);
		return revokedSessions.size();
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