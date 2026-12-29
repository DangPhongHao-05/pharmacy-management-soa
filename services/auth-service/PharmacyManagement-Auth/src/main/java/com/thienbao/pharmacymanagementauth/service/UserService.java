package com.thienbao.pharmacymanagementauth.service;

import com.thienbao.pharmacymanagementauth.dto.request.SignUpRequestDto;
import com.thienbao.pharmacymanagementauth.dto.request.UpdateProfileRequestDto;
import com.thienbao.pharmacymanagementauth.dto.response.UserResponseDto;
import com.thienbao.pharmacymanagementauth.entity.User;
import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.mapper.UserMapper;
import com.thienbao.pharmacymanagementauth.repository.UserRepository;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Objects;
import java.util.regex.Pattern;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class UserService {

	private static final Pattern EMAIL_PATTERN = Pattern.compile("^[A-Za-z0-9+_.-]+@(.+)$");

	UserRepository userRepository;
	UserMapper userMapper;
	PasswordEncoder passwordEncoder;

	@Transactional
	public User createUser(SignUpRequestDto request) {
		throwIfExistsByUsername(request.getUsername());

		User user = userMapper.toUser(request);
		if (request.getPassword() != null && !request.getPassword().isBlank()) {
			user.setPasswordHash(passwordEncoder.encode(request.getPassword()));
		}
		if (user.getProvider() == null) {
			user.setProvider(User.Provider.INTERNAL);
		}
		if (user.getProvider() != User.Provider.INTERNAL) {
			user.setEmailVerified(true);
		}

		return save(user);
	}

	@Transactional
	public User updateProfile(Long userId, UpdateProfileRequestDto request) {
		User user = findByIdOrThrow(userId);

		if (request.getDisplayName() != null && !request.getDisplayName().trim().isEmpty()) {
			user.setDisplayName(request.getDisplayName().trim());
		}

		if (request.getEmail() != null) {
			String newEmail = request.getEmail().trim();
			if (!Objects.equals(user.getEmail(), newEmail)) {
				if (user.getProvider() != null && user.getProvider() != User.Provider.INTERNAL) {
					throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản liên kết mạng xã hội không thể thay đổi địa chỉ email");
				}
				if (!newEmail.isEmpty() && !EMAIL_PATTERN.matcher(newEmail).matches()) {
					throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Định dạng email không hợp lệ");
				}
				user.setEmail(newEmail.isEmpty() ? null : newEmail);
				user.setEmailVerified(false);
				user.setTwoFactorEnabled(false);
			}
		}

		return save(user);
	}

	@Transactional
	public User updateTwoFactorEnabled(Long userId, boolean enabled) {
		findByIdOrThrow(userId);
		if (enabled) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Vui lòng nhập mã xác nhận gửi qua email để bật xác thực 2 yếu tố");
		}
		throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Vui lòng nhập mã xác nhận gửi qua email để tắt xác thực 2 yếu tố");
	}

	@Transactional
	public void updatePassword(String username, String newPassword) {
		User user = findByUsernameOrThrow(username);

		user.setPasswordHash(passwordEncoder.encode(newPassword));

		save(user);
	}

	@Transactional(readOnly = true)
	public List<UserResponseDto> getAllUsers(User.Role role, User.Status status) {
		List<User> users;
		if (role != null && status != null) {
			users = userRepository.findAllByRoleAndStatus(role, status);
		} else if (role != null) {
			users = userRepository.findAllByRole(role);
		} else if (status != null) {
			users = userRepository.findAllByStatus(status);
		} else {
			users = userRepository.findAll();
		}
		return userMapper.toUserResponseDtoList(users);
	}

	@Transactional
	public UserResponseDto lockUser(Long userId, Long currentUserId) {
		if (userId.equals(currentUserId)) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Cannot lock your own account");
		}
		return updateUserStatus(userId, User.Status.INACTIVE, "User account is already locked");
	}

	@Transactional
	public UserResponseDto unlockUser(Long userId) {
		return updateUserStatus(userId, User.Status.ACTIVE, "User account is already active");
	}

	private UserResponseDto updateUserStatus(Long userId, User.Status targetStatus, String alreadyInStateMessage) {
		User user = findByUserIdOrThrow(userId);
		if (user.getStatus() == targetStatus) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, alreadyInStateMessage);
		}

		user.setStatus(targetStatus);
		User savedUser = save(user);
		return userMapper.toUserResponseDto(savedUser);
	}

	@Transactional
	public User save(User user) {
		return userRepository.save(user);
	}

	@Transactional
	public void delete(User user) {
		userRepository.delete(user);
	}

	@Transactional(readOnly = true)
	public User findByUserIdOrThrow(Long userId) {
		return userRepository
				.findById(userId)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "User not found")
				);
	}

	@Transactional(readOnly = true)
	public User findByIdOrThrow(Long userId) {
		return userRepository
				.findById(userId)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "User not found")
				);
	}

	@Transactional(readOnly = true)
	public User findByUsernameOrThrow(String username) {
		return userRepository
				.findByUsername(username)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "User not found")
				);
	}

	@Transactional(readOnly = true)
	public User findByEmailOrThrow(String email) {
		return userRepository
				.findFirstByEmailIgnoreCase(email)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "User not found")
				);
	}

	@Transactional(readOnly = true)
	public User findByUsernameOrEmailOrThrow(String identifier) {
		if (identifier == null || identifier.trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "User identifier must not be empty");
		}
		String trimmed = identifier.trim();
		return userRepository
				.findByUsername(trimmed)
				.or(() -> userRepository.findFirstByEmailIgnoreCase(trimmed))
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "User not found")
				);
	}

	@Transactional(readOnly = true)
	public User findByProviderIdOrThrow(String providerId) {
		return userRepository
				.findByProviderId(providerId)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "User not found")
				);
	}

	@Transactional(readOnly = true)
	public boolean existsByProviderId(String providerId) {
		return userRepository.existsByProviderId(providerId);
	}

	@Transactional(readOnly = true)
	public User.Role findRoleByUsernameOrThrow(String username) {
		return userRepository
				.findRoleByUsername(username)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.NOT_FOUND, "User not found")
				);
	}

	@Transactional(readOnly = true)
	public boolean existsById(Long id) {
		return userRepository.existsById(id);
	}

	@Transactional(readOnly = true)
	public boolean existsByUsername(String username) {
		return userRepository.existsByUsername(username);
	}

	@Transactional(readOnly = true)
	public void throwIfExistsByUsername(String username) {
		if (existsByUsername(username)) {
			throw new GlobalException(GlobalException.Type.ALREADY_EXISTS, "User exists");
		}
	}

	@Transactional(readOnly = true)
	public void throwIfNotExistsByUsername(String username) {
		if (!existsByUsername(username)) {
			throw new GlobalException(GlobalException.Type.NOT_FOUND, "User not found");
		}
	}

	@Transactional(readOnly = true)
	public void throwIfExistsById(Long id) {
		if (existsById(id)) {
			throw new GlobalException(GlobalException.Type.ALREADY_EXISTS, "User exists");
		}
	}

	@Transactional(readOnly = true)
	public void throwIfNotExistsById(Long id) {
		if (!existsById(id)) {
			throw new GlobalException(GlobalException.Type.NOT_FOUND, "User not found");
		}
	}

}
