package com.thienbao.pharmacymanagementauth.oauth2.entity;

import com.thienbao.pharmacymanagementauth.entity.User;

public sealed interface OAuthUser permits GoogleUser, MezonUser {

	User.Provider getProvider();
	String getSub();
	String getCustomUsername();
	String getDisplayName();
	String getAvatarUrl();
	String getEmail();

}
