package com.thienbao.pharmacymanagementauth.dto.response;

import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.annotation.JsonPropertyOrder;
import com.thienbao.pharmacymanagementauth.annotation.DTO;
import com.thienbao.pharmacymanagementauth.entity.User;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.FieldDefaults;

@JsonPropertyOrder(value = {
		"id",
		"displayName",
		"username",
		"role",
		"status"
})
@JsonInclude(value = JsonInclude.Include.NON_NULL)
@FieldDefaults(level = AccessLevel.PRIVATE)
@Setter
@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
@DTO
public class UserResponseDto {

	@JsonProperty(value = "id")
	Long id;

	@JsonProperty(value = "displayName")
	String displayName;

	@JsonProperty(value = "username")
	String username;

	@JsonProperty(value = "role")
	User.Role role;

	@JsonProperty(value = "status")
	User.Status status;

}