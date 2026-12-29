package com.thienbao.pharmacymanagementauth.repository;

import com.thienbao.pharmacymanagementauth.entity.RefreshToken;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

@Repository
public interface RefreshTokenRepository extends JpaRepository<RefreshToken, Long> {

	Optional<RefreshToken> findByJti(String jti);

	List<RefreshToken> findAllByUserIdAndRevokedFalseAndExpiryDateAfterOrderByLastActiveAtDesc(
			Long userId,
			Instant now
	);

	List<RefreshToken> findAllByUserIdAndSessionIdAndRevokedFalse(
			Long userId,
			String sessionId
	);

	boolean existsByUserIdAndSessionIdAndRevokedFalseAndExpiryDateAfter(
			Long userId,
			String sessionId,
			Instant now
	);

	List<RefreshToken> findAllByUserIdAndRevokedFalseAndExpiryDateAfter(
			Long userId,
			Instant now
	);

}