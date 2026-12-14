package com.thienbao.pharmacymanagementauth.security.filter;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;

import java.time.Instant;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

class GatewayRoleAuthenticationFilterTest {

	final GatewayRoleAuthenticationFilter filter = new GatewayRoleAuthenticationFilter();

	@AfterEach
	void clearSecurityContext() {
		SecurityContextHolder.clearContext();
	}

	private JwtAuthenticationToken createJwtAuth() {
		Jwt jwt = Jwt.withTokenValue("token-value")
				.header("alg", "HS512")
				.subject("1")
				.issuedAt(Instant.now())
				.expiresAt(Instant.now().plusSeconds(300))
				.build();
		return new JwtAuthenticationToken(jwt, List.of(), "1");
	}

	@Test
	void doFilter_managerHeaderWithJwt_preservesJwtAndGrantsRoleManager() throws Exception {
		SecurityContextHolder.getContext().setAuthentication(createJwtAuth());

		MockHttpServletRequest request = new MockHttpServletRequest();
		request.addHeader("X-User-Role", "MANAGER");

		filter.doFilter(request, new MockHttpServletResponse(), new MockFilterChain());

		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		assertInstanceOf(JwtAuthenticationToken.class, auth);
		assertTrue(auth.getAuthorities().contains(new SimpleGrantedAuthority("ROLE_MANAGER")));
		assertEquals("1", auth.getName());
	}

	@Test
	void doFilter_prefixedRoleHeader_doesNotDuplicatePrefix() throws Exception {
		SecurityContextHolder.getContext().setAuthentication(createJwtAuth());

		MockHttpServletRequest request = new MockHttpServletRequest();
		request.addHeader("X-User-Role", "ROLE_MANAGER");

		filter.doFilter(request, new MockHttpServletResponse(), new MockFilterChain());

		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		assertTrue(auth.getAuthorities().contains(new SimpleGrantedAuthority("ROLE_MANAGER")));
		assertEquals(1, auth.getAuthorities().size());
	}

	@Test
	void doFilter_staffHeader_grantsRoleStaff() throws Exception {
		SecurityContextHolder.getContext().setAuthentication(createJwtAuth());

		MockHttpServletRequest request = new MockHttpServletRequest();
		request.addHeader("X-User-Role", "STAFF");

		filter.doFilter(request, new MockHttpServletResponse(), new MockFilterChain());

		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		assertTrue(auth.getAuthorities().contains(new SimpleGrantedAuthority("ROLE_STAFF")));
	}

	@Test
	void doFilter_missingHeader_keepsExistingJwtWithoutRoleManager() throws Exception {
		SecurityContextHolder.getContext().setAuthentication(createJwtAuth());

		MockHttpServletRequest request = new MockHttpServletRequest();

		filter.doFilter(request, new MockHttpServletResponse(), new MockFilterChain());

		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		assertInstanceOf(JwtAuthenticationToken.class, auth);
		assertTrue(auth.getAuthorities().isEmpty());
	}

	@Test
	void doFilter_managerHeaderWithoutExistingAuth_setsAuthenticatedPrincipalWithRoleManager() throws Exception {
		MockHttpServletRequest request = new MockHttpServletRequest();
		request.addHeader("X-User-Role", "MANAGER");

		filter.doFilter(request, new MockHttpServletResponse(), new MockFilterChain());

		Authentication auth = SecurityContextHolder.getContext().getAuthentication();
		assertNotNull(auth);
		assertTrue(auth.isAuthenticated());
		assertTrue(auth.getAuthorities().contains(new SimpleGrantedAuthority("ROLE_MANAGER")));
	}

}
