package com.thienbao.pharmacymanagementauth.oauth2.entity;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.thienbao.pharmacymanagementauth.entity.User;
import com.thienbao.pharmacymanagementauth.util.DateTimeUtils;
import com.thienbao.pharmacymanagementauth.util.EmailProcessor;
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
public final class GoogleUser implements OAuthUser {

	@Override
	public User.Provider getProvider() {
		return User.Provider.GOOGLE;
	}

	@JsonProperty(value = "sub")
	String sub;

	@Override
	public String getCustomUsername() {
		return EmailProcessor.extractAndClean(email) + "-" + User.Provider.GOOGLE + "-" + DateTimeUtils.currentTimestamp();
	}

	@JsonProperty(value = "name")
	String displayName;

	@JsonProperty(value = "picture")
	String avatarUrl;

	@JsonProperty(value = "email")
	String email;

}
