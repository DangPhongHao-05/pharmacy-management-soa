package com.thienbao.pharmacymanagementgateway.config;

import com.thienbao.pharmacymanagementgateway.custom.CustomAccessDeniedHandler;
import com.thienbao.pharmacymanagementgateway.custom.CustomAuthenticationEntryPoint;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.boot.security.autoconfigure.web.servlet.PathRequest;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@EnableWebSecurity
@EnableMethodSecurity
@Configuration
public class SecurityConfig {

	CustomAuthenticationEntryPoint customAuthenticationEntryPoint;
	CustomAccessDeniedHandler customAccessDeniedHandler;

	CorsConfig corsConfig;
	JwtConfig jwtConfig;

	@Bean
	public SecurityFilterChain filterChain(HttpSecurity httpSecurity) {
		httpSecurity
				.csrf(AbstractHttpConfigurer::disable)
				.cors(cors -> cors
						.configurationSource(
								corsConfig.corsConfigurationSource()
						)
				)
				.sessionManagement(session -> session
						.sessionCreationPolicy(SessionCreationPolicy.STATELESS)
				)
				.exceptionHandling(exception -> exception
						.authenticationEntryPoint(customAuthenticationEntryPoint)
						.accessDeniedHandler(customAccessDeniedHandler)
				)
				.oauth2ResourceServer(oauth2 -> oauth2
						.authenticationEntryPoint(customAuthenticationEntryPoint)
						//.jwt(Customizer.withDefaults())
						.jwt(jwt -> jwt
								.decoder(
										jwtConfig.accessTokenDecoder()
								)
						)
				)
				.authorizeHttpRequests(authorize -> authorize

						/// AuthController

						.requestMatchers(HttpMethod.POST, "/api/auth/signin").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/signup").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/signout").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/refresh").permitAll()

						.requestMatchers(HttpMethod.GET, "/api/auth/user").authenticated()
						.requestMatchers(HttpMethod.GET, "/api/auth/state").authenticated()
						.requestMatchers(HttpMethod.PUT, "/api/auth/2fa").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/enable/send-code").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/enable/confirm").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/disable/send-code").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/disable/confirm").authenticated()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/verify-signin").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/2fa/resend-signin").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/auth/sessions").authenticated()
						.requestMatchers(HttpMethod.DELETE, "/api/auth/sessions/**").authenticated()

						/// OAuthController

						.requestMatchers("/api/auth/google/**").denyAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/mezon/signin").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/auth/mezon/exchange").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/auth/mezon/callback").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/auth/instance").permitAll()

						/// Sales webhooks & PayOS return/cancel pages (public)

						.requestMatchers(HttpMethod.POST, "/api/sale/webhooks/payos").permitAll()
						.requestMatchers(HttpMethod.POST, "/api/sale/webhooks/zalo").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/sale/payos/return").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/sale/payos/cancel").permitAll()

						/// Public & Health

						.requestMatchers("/api/public/**").permitAll()
						.requestMatchers(HttpMethod.GET, "/health").permitAll()
						.requestMatchers(HttpMethod.GET, "/api/report/health").permitAll()

						// actuator
						.requestMatchers("/actuator/**").permitAll()

						.anyRequest().authenticated()
				);

		return httpSecurity.build();
	}

}
