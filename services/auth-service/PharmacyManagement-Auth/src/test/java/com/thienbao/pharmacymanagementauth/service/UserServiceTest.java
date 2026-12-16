package com.thienbao.pharmacymanagementauth.service;

import com.thienbao.pharmacymanagementauth.dto.response.UserResponseDto;
import com.thienbao.pharmacymanagementauth.entity.User;
import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.mapper.UserMapper;
import com.thienbao.pharmacymanagementauth.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class UserServiceTest {

	@Mock
	UserRepository userRepository;

	@Mock
	UserMapper userMapper;

	@Mock
	PasswordEncoder passwordEncoder;

	@InjectMocks
	UserService userService;

	private User createUser(Long id, String username, User.Role role, User.Status status) {
		return User.builder()
				.id(id)
				.displayName(username)
				.username(username)
				.role(role)
				.status(status)
				.build();
	}

	private UserResponseDto createDto(User user) {
		return UserResponseDto.builder()
				.id(user.getId())
				.displayName(user.getDisplayName())
				.username(user.getUsername())
				.role(user.getRole())
				.status(user.getStatus())
				.build();
	}

	@Test
	void getAllUsers_noFilter_returnsAllUsers() {
		User user = createUser(1L, "staff1", User.Role.STAFF, User.Status.ACTIVE);
		List<User> users = List.of(user);
		List<UserResponseDto> expected = List.of(createDto(user));

		when(userRepository.findAll()).thenReturn(users);
		when(userMapper.toUserResponseDtoList(users)).thenReturn(expected);

		List<UserResponseDto> result = userService.getAllUsers(null, null);

		assertEquals(expected, result);
		verify(userRepository).findAll();
	}

	@Test
	void getAllUsers_roleOnly_filtersByRole() {
		User user = createUser(1L, "manager1", User.Role.MANAGER, User.Status.ACTIVE);
		List<User> users = List.of(user);
		List<UserResponseDto> expected = List.of(createDto(user));

		when(userRepository.findAllByRole(User.Role.MANAGER)).thenReturn(users);
		when(userMapper.toUserResponseDtoList(users)).thenReturn(expected);

		List<UserResponseDto> result = userService.getAllUsers(User.Role.MANAGER, null);

		assertEquals(expected, result);
		verify(userRepository).findAllByRole(User.Role.MANAGER);
	}

	@Test
	void getAllUsers_statusOnly_filtersByStatus() {
		User user = createUser(2L, "staff2", User.Role.STAFF, User.Status.INACTIVE);
		List<User> users = List.of(user);
		List<UserResponseDto> expected = List.of(createDto(user));

		when(userRepository.findAllByStatus(User.Status.INACTIVE)).thenReturn(users);
		when(userMapper.toUserResponseDtoList(users)).thenReturn(expected);

		List<UserResponseDto> result = userService.getAllUsers(null, User.Status.INACTIVE);

		assertEquals(expected, result);
		verify(userRepository).findAllByStatus(User.Status.INACTIVE);
	}

	@Test
	void getAllUsers_roleAndStatus_filtersByRoleAndStatus() {
		User user = createUser(3L, "staff3", User.Role.STAFF, User.Status.ACTIVE);
		List<User> users = List.of(user);
		List<UserResponseDto> expected = List.of(createDto(user));

		when(userRepository.findAllByRoleAndStatus(User.Role.STAFF, User.Status.ACTIVE)).thenReturn(users);
		when(userMapper.toUserResponseDtoList(users)).thenReturn(expected);

		List<UserResponseDto> result = userService.getAllUsers(User.Role.STAFF, User.Status.ACTIVE);

		assertEquals(expected, result);
		verify(userRepository).findAllByRoleAndStatus(User.Role.STAFF, User.Status.ACTIVE);
	}

	@Test
	void lockUser_success_setsInactiveAndReturnsDto() {
		User user = createUser(2L, "staff1", User.Role.STAFF, User.Status.ACTIVE);
		UserResponseDto expected = UserResponseDto.builder()
				.id(2L)
				.displayName("staff1")
				.username("staff1")
				.role(User.Role.STAFF)
				.status(User.Status.INACTIVE)
				.build();

		when(userRepository.findById(2L)).thenReturn(Optional.of(user));
		when(userRepository.save(user)).thenReturn(user);
		when(userMapper.toUserResponseDto(user)).thenReturn(expected);

		UserResponseDto result = userService.lockUser(2L, 1L);

		assertEquals(User.Status.INACTIVE, user.getStatus());
		assertEquals(expected, result);
		verify(userRepository).save(user);
	}

	@Test
	void lockUser_selfLock_throwsInvalidRequest() {
		GlobalException exception = assertThrows(
				GlobalException.class,
				() -> userService.lockUser(1L, 1L)
		);

		assertEquals(GlobalException.Type.INVALID_REQUEST.getCode(), exception.getCode());
	}

	@Test
	void lockUser_alreadyLocked_throwsInvalidRequest() {
		User user = createUser(2L, "staff1", User.Role.STAFF, User.Status.INACTIVE);
		when(userRepository.findById(2L)).thenReturn(Optional.of(user));

		GlobalException exception = assertThrows(
				GlobalException.class,
				() -> userService.lockUser(2L, 1L)
		);

		assertEquals(GlobalException.Type.INVALID_REQUEST.getCode(), exception.getCode());
	}

	@Test
	void lockUser_notFound_throwsNotFound() {
		when(userRepository.findById(99L)).thenReturn(Optional.empty());

		GlobalException exception = assertThrows(
				GlobalException.class,
				() -> userService.lockUser(99L, 1L)
		);

		assertEquals(GlobalException.Type.NOT_FOUND.getCode(), exception.getCode());
	}

	@Test
	void unlockUser_success_setsActiveAndReturnsDto() {
		User user = createUser(2L, "staff1", User.Role.STAFF, User.Status.INACTIVE);
		UserResponseDto expected = UserResponseDto.builder()
				.id(2L)
				.displayName("staff1")
				.username("staff1")
				.role(User.Role.STAFF)
				.status(User.Status.ACTIVE)
				.build();

		when(userRepository.findById(2L)).thenReturn(Optional.of(user));
		when(userRepository.save(user)).thenReturn(user);
		when(userMapper.toUserResponseDto(user)).thenReturn(expected);

		UserResponseDto result = userService.unlockUser(2L);

		assertEquals(User.Status.ACTIVE, user.getStatus());
		assertEquals(expected, result);
		verify(userRepository).save(user);
	}

	@Test
	void unlockUser_alreadyActive_throwsInvalidRequest() {
		User user = createUser(2L, "staff1", User.Role.STAFF, User.Status.ACTIVE);
		when(userRepository.findById(2L)).thenReturn(Optional.of(user));

		GlobalException exception = assertThrows(
				GlobalException.class,
				() -> userService.unlockUser(2L)
		);

		assertEquals(GlobalException.Type.INVALID_REQUEST.getCode(), exception.getCode());
	}

}
