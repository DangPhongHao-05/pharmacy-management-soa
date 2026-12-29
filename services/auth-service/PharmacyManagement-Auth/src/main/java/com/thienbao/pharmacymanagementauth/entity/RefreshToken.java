package com.thienbao.pharmacymanagementauth.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.FieldDefaults;

import java.time.Instant;

@Entity
@FieldDefaults(level = AccessLevel.PRIVATE)
@Setter
@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
@Table(
		name = "refresh_tokens",
		indexes = {
				@Index(name = "index_refresh_tokens_jti", columnList = "jti"),
				@Index(name = "index_refresh_tokens_expiry_date", columnList = "expiry_date"),
				@Index(name = "index_refresh_tokens_user_id_revoked", columnList = "user_id, revoked")
		}
)
public class RefreshToken {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "id", nullable = false)
	Long id;

	@Column(name = "jti", nullable = false, unique = true)
	String jti;

	@Column(name = "user_id", nullable = true)
	Long userId;

	@Column(name = "session_id", nullable = true)
	String sessionId;

	@Column(name = "device_name", nullable = true)
	String deviceName;

	@Column(name = "user_agent", nullable = true)
	String userAgent;

	@Column(name = "ip_address", nullable = true)
	String ipAddress;

	@Column(name = "created_at", nullable = true)
	Instant createdAt;

	@Column(name = "last_active_at", nullable = true)
	Instant lastActiveAt;

	@Column(name = "expiry_date", nullable = false)
	Instant expiryDate;

	@Column(name = "revoked", nullable = false)
	Boolean revoked;

	@PrePersist
	public void prePersist() {
		if (revoked == null) {
			revoked = false;
		}
		Instant now = Instant.now();
		if (createdAt == null) {
			createdAt = now;
		}
		if (lastActiveAt == null) {
			lastActiveAt = now;
		}
	}

}