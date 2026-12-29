package com.thienbao.pharmacymanagementauth.config;

import com.thienbao.pharmacymanagementauth.custom.CustomAccessDeniedHandler;
import com.thienbao.pharmacymanagementauth.custom.CustomAuthenticationEntryPoint;
import com.thienbao.pharmacymanagementauth.security.filter.GatewayRoleAuthenticationFilter;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.server.resource.web.authentication.BearerTokenAuthenticationFilter;
import org.springframework.security.web.SecurityFilterChain;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@EnableWebSecurity
@EnableMethodSecurity
@Configuration
public class SecurityConfig {

	CustomAuthenticationEntryPoint customAuthenticationEntryPoint;
	CustomAccessDeniedHandler customAccessDeniedHandler;
	GatewayRoleAuthenticationFilter gatewayRoleAuthenticationFilter;

	JwtConfig jwtConfig;

	@Bean
	public SecurityFilterChain filterChain(HttpSecurity httpSecurity) {
		httpSecurity
				.csrf(AbstractHttpConfigurer::disable)
				.sessionManagement(session -> session
						.sessionCreationPolicy(SessionCreationPolicy.STATELESS)
				)
				.exceptionHandling(exception -> exception
						.authenticationEntryPoint(customAuthenticationEntryPoint)
						.accessDeniedHandler(customAccessDeniedHandler)
				)
				.oauth2ResourceServer(oauth2 -> oauth2
						.authenticationEntryPoint(customAuthenticationEntryPoint)
						.jwt(jwt -> jwt
								.decoder(
										jwtConfig.accessTokenDecoder()
								)
						)
				)
				.addFilterAfter(gatewayRoleAuthenticationFilter, BearerTokenAuthenticationFilter.class)
				.authorizeHttpRequests(authorize -> authorize

						/// AuthController

						.requestMatchers(HttpMethod.POST, "/api/auth/signin").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/signup").hasRole("MANAGER")
						.requestMatchers(HttpMethod.POST, "/api/auth/signout").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/refresh").permitAll()

						.requestMatchers(HttpMethod.GET, "/api/auth/user").authenticated()
						.requestMatchers(HttpMethod.GET, "/api/auth/state").authenticated()
						.requestMatchers(HttpMethod.GET, "/api/auth/instance").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/validate").authenticated()
						.requestMatchers(HttpMethod.GET, "/api/auth/validate").authenticated()
						.requestMatchers(HttpMethod.PUT, "/api/auth/profile").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/change-password").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/email/send-verification").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/email/verify").authenticated()
						.requestMatchers(HttpMethod.PUT, "/api/auth/2fa").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/enable/send-code").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/enable/confirm").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/disable/send-code").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/disable/confirm").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/verify-signin").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/resend-signin").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/auth/sessions").authenticated()
						.requestMatchers(HttpMethod.DELETE, "/api/auth/sessions/**").authenticated()

						/// UserController

						.requestMatchers(HttpMethod.GET, "/api/auth/users").authenticated()
						.requestMatchers(HttpMethod.PATCH, "/api/auth/users/*/lock").authenticated()
						.requestMatchers(HttpMethod.PATCH, "/api/auth/users/*/unlock").authenticated()

						/// OAuthController

						.requestMatchers("/api/auth/google/**").denyAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/mezon/signin").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/mezon/exchange").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/auth/mezon/callback").permitAll()

						.anyRequest().authenticated()
				);

		return httpSecurity.build();
	}

}
