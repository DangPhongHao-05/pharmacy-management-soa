package com.thienbao.pharmacymanagementauth.security;

import com.thienbao.pharmacymanagementauth.constant.WarningConstant;
import com.thienbao.pharmacymanagementauth.service.AuthService;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.stereotype.Component;

@SuppressWarnings(value = {WarningConstant.UNUSED})
@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Component("TokenSecurity")
public class TokenSecurity {

	AuthService authService;

	public boolean isValid() {
		authService.getAuthentication();
		return true;
	}

}
