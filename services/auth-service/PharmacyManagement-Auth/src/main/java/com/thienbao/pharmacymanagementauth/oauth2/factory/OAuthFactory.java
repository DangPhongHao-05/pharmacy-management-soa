package com.thienbao.pharmacymanagementauth.oauth2.factory;

import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.oauth2.strategy.OAuthStrategy;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.stereotype.Component;

import java.util.Map;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Component
public class OAuthFactory {

	Map<String, OAuthStrategy> strategies;

	public OAuthStrategy getStrategy(String provider) {
		if (provider == null || OAuthStrategy.GOOGLE.equalsIgnoreCase(provider)) {
			throw new GlobalException(GlobalException.Type.FORBIDDEN, "Chức năng đăng nhập bằng Google đã bị đóng");
		}
		OAuthStrategy strategy = strategies.get(provider.toLowerCase());
		if (strategy == null) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Hệ thống chưa hỗ trợ đăng nhập bằng: " + provider);
		}
		return strategy;
	}

}
