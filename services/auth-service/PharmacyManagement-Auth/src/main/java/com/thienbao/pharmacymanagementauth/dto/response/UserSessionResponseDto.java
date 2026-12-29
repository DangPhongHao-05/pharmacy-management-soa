package com.thienbao.pharmacymanagementauth.dto.response;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.annotation.JsonPropertyOrder;
import com.thienbao.pharmacymanagementauth.annotation.DTO;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.FieldDefaults;

import java.time.Instant;

@JsonPropertyOrder(value = {
		"session_id",
		"device_name",
		"ip_address",
		"user_agent",
		"created_at",
		"last_active_at",
		"expires_at",
		"current"
})
@JsonInclude(value = JsonInclude.Include.NON_NULL)
@FieldDefaults(level = AccessLevel.PRIVATE)
@Setter
@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
@DTO
public class UserSessionResponseDto {

	@JsonProperty(value = "session_id")
	String sessionId;

	@JsonProperty(value = "device_name")
	String deviceName;

	@JsonProperty(value = "ip_address")
	String ipAddress;

	@JsonProperty(value = "user_agent")
	String userAgent;

	@JsonProperty(value = "created_at")
	Instant createdAt;

	@JsonProperty(value = "last_active_at")
	Instant lastActiveAt;

	@JsonProperty(value = "expires_at")
	Instant expiresAt;

	@JsonProperty(value = "current")
	Boolean current;

}
