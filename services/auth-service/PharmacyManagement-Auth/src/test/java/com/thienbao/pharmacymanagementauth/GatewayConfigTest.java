package com.thienbao.pharmacymanagementauth;

import com.thienbao.pharmacymanagementauth.service.JwtService;
import org.junit.jupiter.api.Test;
import org.springframework.http.converter.HttpMessageConverter;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.web.servlet.function.RouterFunction;
import org.springframework.web.servlet.function.ServerRequest;
import org.springframework.web.servlet.function.ServerResponse;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;

class GatewayConfigTest {

	@Test
	void gatewayRoutesDoNotMatchAuthPaths() {
		GatewayConfig gatewayConfig = new GatewayConfig(mock(JwtService.class));
		List<RouterFunction<ServerResponse>> routes = List.of(
				gatewayConfig.coreRoute(),
				gatewayConfig.saleRoute(),
				gatewayConfig.reportRoute()
		);

		MockHttpServletRequest authServletRequest = new MockHttpServletRequest("POST", "/api/auth/signin");
		ServerRequest authRequest = ServerRequest.create(authServletRequest, List.<HttpMessageConverter<?>>of());

		for (RouterFunction<ServerResponse> route : routes) {
			assertThat(route.route(authRequest)).isEmpty();
		}

		MockHttpServletRequest coreServletRequest = new MockHttpServletRequest("GET", "/api/core/items");
		ServerRequest coreRequest = ServerRequest.create(coreServletRequest, List.<HttpMessageConverter<?>>of());
		assertThat(gatewayConfig.coreRoute().route(coreRequest)).isPresent();
	}

}
