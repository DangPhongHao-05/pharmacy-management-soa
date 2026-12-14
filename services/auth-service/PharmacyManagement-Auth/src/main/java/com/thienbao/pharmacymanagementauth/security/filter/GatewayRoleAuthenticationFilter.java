package com.thienbao.pharmacymanagementauth.security.filter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.jspecify.annotations.NullMarked;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

@Component
public class GatewayRoleAuthenticationFilter extends OncePerRequestFilter {

	public static final String HEADER_USER_ROLE = "X-User-Role";

	@NullMarked
	@Override
	protected void doFilterInternal(
			HttpServletRequest request,
			HttpServletResponse response,
			FilterChain filterChain
	) throws ServletException, IOException {
		String roleHeader = request.getHeader(HEADER_USER_ROLE);

		if (roleHeader != null && !roleHeader.isBlank()) {
			String normalized = roleHeader.trim().toUpperCase();
			String authorityName = normalized.startsWith("ROLE_") ? normalized : "ROLE_" + normalized;
			List<GrantedAuthority> authorities = List.of(new SimpleGrantedAuthority(authorityName));

			Authentication existing = SecurityContextHolder.getContext().getAuthentication();
			if (existing instanceof JwtAuthenticationToken jwtAuth) {
				SecurityContextHolder.getContext().setAuthentication(
						new JwtAuthenticationToken(jwtAuth.getToken(), authorities, jwtAuth.getName())
				);
			} else if (existing == null) {
				SecurityContextHolder.getContext().setAuthentication(
						UsernamePasswordAuthenticationToken.authenticated("gateway-user", null, authorities)
				);
			}
		}

		filterChain.doFilter(request, response);
	}

}
