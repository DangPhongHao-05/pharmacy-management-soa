package com.thienbao.pharmacymanagementauth.controller;

import com.thienbao.pharmacymanagementauth.dto.ResponseDTO;
import com.thienbao.pharmacymanagementauth.dto.response.UserResponseDto;
import com.thienbao.pharmacymanagementauth.entity.User;
import com.thienbao.pharmacymanagementauth.service.AuthService;
import com.thienbao.pharmacymanagementauth.service.JwtService;
import com.thienbao.pharmacymanagementauth.service.UserService;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@RequestMapping("/api/auth/users")
@RestController
public class UserController {

	UserService userService;
	AuthService authService;
	JwtService jwtService;

	@PreAuthorize("hasRole('MANAGER')")
	@GetMapping
	public ResponseDTO<List<UserResponseDto>> getAllUsers(
			@RequestParam(required = false) User.Role role,
			@RequestParam(required = false) User.Status status
	) {
		validateJwtIfPresent();
		return ResponseDTO.ok("Get users successful", userService.getAllUsers(role, status));
	}

	@PreAuthorize("hasRole('MANAGER')")
	@PatchMapping("/{id}/lock")
	public ResponseDTO<UserResponseDto> lockUser(
			@PathVariable Long id,
			@RequestHeader(value = "X-User-Id", required = false) Long headerUserId
	) {
		Authentication jwtAuth = validateJwtIfPresent();
		Long currentUserId = jwtAuth != null
				? jwtService.extractUserIdFromAuthentication(jwtAuth)
				: headerUserId;
		return ResponseDTO.ok("Lock user successful", userService.lockUser(id, currentUserId));
	}

	@PreAuthorize("hasRole('MANAGER')")
	@PatchMapping("/{id}/unlock")
	public ResponseDTO<UserResponseDto> unlockUser(@PathVariable Long id) {
		validateJwtIfPresent();
		return ResponseDTO.ok("Unlock user successful", userService.unlockUser(id));
	}

	private Authentication validateJwtIfPresent() {
		Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
		if (authentication instanceof JwtAuthenticationToken) {
			return authService.getAuthentication();
		}
		return null;
	}

}
