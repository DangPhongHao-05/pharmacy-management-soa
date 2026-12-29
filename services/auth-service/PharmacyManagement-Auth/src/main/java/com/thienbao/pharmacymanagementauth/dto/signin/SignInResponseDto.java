package com.thienbao.pharmacymanagementauth.dto.signin;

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

@JsonPropertyOrder(value = {
		"access_token",
		"refresh_token",
		"requires_two_factor",
		"challenge_token",
		"masked_email"
})
@JsonInclude(value = JsonInclude.Include.NON_NULL)
@FieldDefaults(level = AccessLevel.PRIVATE)
@Setter
@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
@DTO
public final class SignInResponseDto {

	@JsonProperty(value = "access_token")
	String accessToken;

	@JsonProperty(value = "refresh_token")
	String refreshToken;

	@JsonProperty(value = "requires_two_factor")
	Boolean requiresTwoFactor;

	@JsonProperty(value = "challenge_token")
	String challengeToken;

	@JsonProperty(value = "masked_email")
	String maskedEmail;

}