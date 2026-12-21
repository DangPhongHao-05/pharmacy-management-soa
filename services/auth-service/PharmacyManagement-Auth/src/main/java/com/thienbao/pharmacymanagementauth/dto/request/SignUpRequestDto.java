package com.thienbao.pharmacymanagementauth.dto.request;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.thienbao.pharmacymanagementauth.annotation.DTO;
import com.thienbao.pharmacymanagementauth.entity.User;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.FieldDefaults;

@FieldDefaults(level = AccessLevel.PRIVATE)
@Setter
@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
@DTO
public final class SignUpRequestDto {

	@JsonProperty(value = "provider")
	User.Provider provider;

	@JsonProperty(value = "provider_id")
	String providerId;

	@JsonProperty(value = "username")
	String username;

	@JsonProperty(value = "password")
	String password;

	@JsonProperty(value = "display_name")
	String displayName;

	@JsonProperty(value = "avatar_url")
	String avatarUrl;

	@JsonProperty(value = "email")
	String email;

}