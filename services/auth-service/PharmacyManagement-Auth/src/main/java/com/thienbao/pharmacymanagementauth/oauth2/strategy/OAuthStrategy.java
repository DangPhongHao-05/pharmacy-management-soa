package com.thienbao.pharmacymanagementauth.oauth2.strategy;

import com.thienbao.pharmacymanagementauth.constant.WarningConstant;
import com.thienbao.pharmacymanagementauth.dto.signin.SignInResponseDto;

@SuppressWarnings({WarningConstant.SPELL_CHECKING_INSPECTION})
public interface OAuthStrategy {

	String GOOGLE = "google";
	String MEZON = "mezon";

	String getName();
	String getAuthUrl(String state);
	SignInResponseDto auth(String accessToken);

}
