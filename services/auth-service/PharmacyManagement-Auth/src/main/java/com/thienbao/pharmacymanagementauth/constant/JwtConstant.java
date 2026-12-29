package com.thienbao.pharmacymanagementauth.constant;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public final class JwtConstant {

	@Value(value = "${jwt.signer-key}")
	public String SIGNER_KEY;

	public static final String CLAIM_USERNAME = "username";

	public static final String CLAIM_ROLE = "role";

	public static final String CLAIM_TYPE = "type";

	public static final String CLAIM_SESSION_ID = "sid";

	public static final String TYPE_ACCESS = "access";

	public static final String TYPE_REFRESH = "refresh";

	public static final String TYPE_TWO_FACTOR = "2fa_challenge";

}