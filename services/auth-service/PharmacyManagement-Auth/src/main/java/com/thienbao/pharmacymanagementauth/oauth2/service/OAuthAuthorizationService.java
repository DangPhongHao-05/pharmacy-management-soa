package com.thienbao.pharmacymanagementauth.oauth2.service;

import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.mapper.UserProviderMapper;
import com.thienbao.pharmacymanagementauth.oauth2.dto.ExchangeOAuthAuthorizationCodeRequest;
import com.thienbao.pharmacymanagementauth.oauth2.entity.OAuthAuthorization;
import com.thienbao.pharmacymanagementauth.oauth2.repository.OAuthAuthorizationRepository;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Locale;
import java.util.Objects;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class OAuthAuthorizationService {

	OAuthAuthorizationRepository oAuthAuthorizationRepository;

	@Transactional
	public OAuthAuthorization create(
			String code,
			String origin,
			String provider,
			String accessToken,
			String refreshToken
	) {
		OAuthAuthorization newOAuthAuthorization = OAuthAuthorization.builder()
				.code(code)
				.origin(origin)
				.provider(UserProviderMapper.toUserProvider(provider))
				.accessToken(accessToken)
				.refreshToken(refreshToken)
				.build();

		return save(newOAuthAuthorization);
	}

	@Transactional
	public OAuthAuthorization exchange(String origin, String provider, ExchangeOAuthAuthorizationCodeRequest request) {
		OAuthAuthorization currentOAuthAuthorization = findByOriginAndCodeOrThrow(origin, request.getOAuthAuthorizationCode());

		if (!Objects.equals(provider.toLowerCase(Locale.ROOT), currentOAuthAuthorization.getProvider().name().toLowerCase(Locale.ROOT))) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Invalid request");
		}
		if (currentOAuthAuthorization.getExpiryDate().isBefore(Instant.now())) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "OAuth authorization code expired");
		}
		if (currentOAuthAuthorization.getUsed()) {
			throw new GlobalException(GlobalException.Type.INVALID_AUTHENTICATION, "OAuth authorization code already used");
		}

		currentOAuthAuthorization.setUsed(true);

		return save(currentOAuthAuthorization);
	}

	@Transactional
	public OAuthAuthorization save(OAuthAuthorization oAuthAuthorization) {
		return oAuthAuthorizationRepository.save(oAuthAuthorization);
	}

	@Transactional(readOnly = true)
	public OAuthAuthorization findByOriginAndCodeOrThrow(String origin, String code) {
		return oAuthAuthorizationRepository
				.findByOriginAndCode(origin, code)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "OAuth authorization code not found")
				);
	}

}
