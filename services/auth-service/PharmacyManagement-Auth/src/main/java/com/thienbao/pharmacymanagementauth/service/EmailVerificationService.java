package com.thienbao.pharmacymanagementauth.service;

import com.thienbao.pharmacymanagementauth.entity.EmailVerification;
import com.thienbao.pharmacymanagementauth.entity.User;
import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import com.thienbao.pharmacymanagementauth.repository.EmailVerificationRepository;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.regex.Pattern;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RequiredArgsConstructor
@Service
public class EmailVerificationService {

	private static final Pattern EMAIL_PATTERN = Pattern.compile("^[A-Za-z0-9+_.-]+@(.+)$");
	private static final SecureRandom RANDOM = new SecureRandom();

	EmailVerificationRepository emailVerificationRepository;
	UserService userService;
	EmailSenderService emailSenderService;

	@Transactional
	public String sendVerificationCode(Long userId, String targetEmail) {
		User user = userService.findByIdOrThrow(userId);

		if (user.getProvider() != null && user.getProvider() != User.Provider.INTERNAL) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản liên kết mạng xã hội không thể thay đổi hoặc gửi mã xác thực email");
		}

		String email = (targetEmail != null && !targetEmail.trim().isEmpty())
				? targetEmail.trim()
				: user.getEmail();

		if (email == null || email.trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Vui lòng cung cấp địa chỉ email để xác thực");
		}

		if (!EMAIL_PATTERN.matcher(email).matches()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Định dạng email không hợp lệ");
		}

		String code = String.format("%06d", RANDOM.nextInt(1_000_000));
		Instant expiresAt = Instant.now().plus(15, ChronoUnit.MINUTES);

		EmailVerification verification = EmailVerification.builder()
				.userId(userId)
				.email(email)
				.code(code)
				.expiresAt(expiresAt)
				.verified(false)
				.createdAt(Instant.now())
				.build();

		emailVerificationRepository.save(verification);

		// Gửi email thực tế qua máy chủ SMTP
		emailSenderService.sendVerificationOtpEmail(email, code, user.getDisplayName());

		return code;
	}

	@Transactional
	public User verifyEmail(Long userId, String code) {
		if (code == null || code.trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác thực không được để trống");
		}

		User user = userService.findByIdOrThrow(userId);
		if (user.getProvider() != null && user.getProvider() != User.Provider.INTERNAL) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản liên kết mạng xã hội không thể thay đổi hoặc xác thực lại email");
		}

		EmailVerification verification = emailVerificationRepository
				.findTopByUserIdAndCodeAndVerifiedFalseOrderByCreatedAtDesc(userId, code.trim())
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác thực không hợp lệ hoặc đã hết hạn")
				);

		if (verification.getExpiresAt().isBefore(Instant.now())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác thực đã hết hạn, vui lòng yêu cầu mã mới");
		}

		verification.setVerified(true);
		emailVerificationRepository.save(verification);

		user.setEmail(verification.getEmail());
		user.setEmailVerified(true);

		return userService.save(user);
	}

	@Transactional
	public EmailVerification createAndSendTwoFactorCode(User user) {
		String email = user.getEmail();
		if (email == null || email.trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản chưa có địa chỉ email để nhận mã 2FA");
		}

		String code = String.format("%06d", RANDOM.nextInt(1_000_000));
		Instant expiresAt = Instant.now().plus(5, ChronoUnit.MINUTES);

		EmailVerification verification = EmailVerification.builder()
				.userId(user.getId())
				.email(email.trim())
				.code(code)
				.expiresAt(expiresAt)
				.verified(false)
				.createdAt(Instant.now())
				.build();

		EmailVerification saved = emailVerificationRepository.save(verification);

		emailSenderService.sendTwoFactorOtpEmail(email.trim(), code, user.getDisplayName());

		return saved;
	}

	@Transactional
	public void verifyTwoFactorCode(Long userId, Long verificationId, String code) {
		if (code == null || code.trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác thực 2 yếu tố không được để trống");
		}

		EmailVerification verification = emailVerificationRepository
				.findByIdAndUserIdAndVerifiedFalse(verificationId, userId)
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác thực không hợp lệ hoặc đã được sử dụng")
				);

		if (verification.getExpiresAt().isBefore(Instant.now())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác thực đã hết hạn, vui lòng yêu cầu mã mới");
		}

		if (!verification.getCode().equals(code.trim())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác thực 2 yếu tố không chính xác");
		}

		verification.setVerified(true);
		emailVerificationRepository.save(verification);
	}

	@Transactional
	public void sendEnableTwoFactorCode(Long userId) {
		User user = userService.findByIdOrThrow(userId);
		if (user.getProvider() != null && user.getProvider() != User.Provider.INTERNAL) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Chỉ tài khoản đăng nhập hệ thống mới hỗ trợ xác thực 2 yếu tố qua email");
		}
		if (user.getEmail() == null || user.getEmail().trim().isEmpty() || !Boolean.TRUE.equals(user.getEmailVerified())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Vui lòng liên kết và xác thực email trước khi bật xác thực 2 yếu tố");
		}
		if (Boolean.TRUE.equals(user.getTwoFactorEnabled())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Xác thực 2 yếu tố đã được bật");
		}

		String email = user.getEmail().trim();
		String code = String.format("%06d", RANDOM.nextInt(1_000_000));
		Instant expiresAt = Instant.now().plus(5, ChronoUnit.MINUTES);

		EmailVerification verification = EmailVerification.builder()
				.userId(userId)
				.email(email)
				.code(code)
				.expiresAt(expiresAt)
				.verified(false)
				.createdAt(Instant.now())
				.build();

		emailVerificationRepository.save(verification);
		emailSenderService.sendEnableTwoFactorOtpEmail(email, code, user.getDisplayName());
	}

	@Transactional
	public User confirmEnableTwoFactor(Long userId, String code) {
		if (code == null || code.trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận không được để trống");
		}

		User user = userService.findByIdOrThrow(userId);
		if (user.getProvider() != null && user.getProvider() != User.Provider.INTERNAL) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Chỉ tài khoản đăng nhập hệ thống mới hỗ trợ xác thực 2 yếu tố qua email");
		}
		if (user.getEmail() == null || user.getEmail().trim().isEmpty() || !Boolean.TRUE.equals(user.getEmailVerified())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Vui lòng liên kết và xác thực email trước khi bật xác thực 2 yếu tố");
		}
		if (Boolean.TRUE.equals(user.getTwoFactorEnabled())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Xác thực 2 yếu tố đã được bật");
		}

		EmailVerification verification = emailVerificationRepository
				.findTopByUserIdAndCodeAndVerifiedFalseOrderByCreatedAtDesc(userId, code.trim())
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận không hợp lệ hoặc đã hết hạn")
				);

		if (!verification.getEmail().equalsIgnoreCase(user.getEmail().trim())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận không hợp lệ cho địa chỉ email hiện tại");
		}

		if (verification.getExpiresAt().isBefore(Instant.now())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận đã hết hạn, vui lòng yêu cầu mã mới");
		}

		verification.setVerified(true);
		emailVerificationRepository.save(verification);

		user.setTwoFactorEnabled(true);
		return userService.save(user);
	}

	@Transactional
	public void sendDisableTwoFactorCode(Long userId) {
		User user = userService.findByIdOrThrow(userId);
		if (user.getProvider() != null && user.getProvider() != User.Provider.INTERNAL) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Chỉ tài khoản đăng nhập hệ thống mới hỗ trợ xác thực 2 yếu tố qua email");
		}
		if (user.getEmail() == null || user.getEmail().trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản chưa có địa chỉ email để nhận mã xác nhận");
		}
		if (!Boolean.TRUE.equals(user.getTwoFactorEnabled())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Xác thực 2 yếu tố chưa được bật");
		}

		String email = user.getEmail().trim();
		String code = String.format("%06d", RANDOM.nextInt(1_000_000));
		Instant expiresAt = Instant.now().plus(5, ChronoUnit.MINUTES);

		EmailVerification verification = EmailVerification.builder()
				.userId(userId)
				.email(email)
				.code(code)
				.expiresAt(expiresAt)
				.verified(false)
				.createdAt(Instant.now())
				.build();

		emailVerificationRepository.save(verification);
		emailSenderService.sendDisableTwoFactorOtpEmail(email, code, user.getDisplayName());
	}

	@Transactional
	public User confirmDisableTwoFactor(Long userId, String code) {
		if (code == null || code.trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận không được để trống");
		}

		User user = userService.findByIdOrThrow(userId);
		if (user.getProvider() != null && user.getProvider() != User.Provider.INTERNAL) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Chỉ tài khoản đăng nhập hệ thống mới hỗ trợ xác thực 2 yếu tố qua email");
		}
		if (user.getEmail() == null || user.getEmail().trim().isEmpty()) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Tài khoản chưa có địa chỉ email để xác nhận");
		}
		if (!Boolean.TRUE.equals(user.getTwoFactorEnabled())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Xác thực 2 yếu tố chưa được bật");
		}

		EmailVerification verification = emailVerificationRepository
				.findTopByUserIdAndCodeAndVerifiedFalseOrderByCreatedAtDesc(userId, code.trim())
				.orElseThrow(() ->
						new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận không hợp lệ hoặc đã hết hạn")
				);

		if (!verification.getEmail().equalsIgnoreCase(user.getEmail().trim())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận không hợp lệ cho địa chỉ email hiện tại");
		}

		if (verification.getExpiresAt().isBefore(Instant.now())) {
			throw new GlobalException(GlobalException.Type.INVALID_REQUEST, "Mã xác nhận đã hết hạn, vui lòng yêu cầu mã mới");
		}

		verification.setVerified(true);
		emailVerificationRepository.save(verification);

		user.setTwoFactorEnabled(false);
		return userService.save(user);
	}

	@Transactional
	public void invalidateChallenge(Long userId, Long verificationId) {
		emailVerificationRepository
				.findByIdAndUserIdAndVerifiedFalse(verificationId, userId)
				.ifPresent(verification -> {
					verification.setVerified(true);
					emailVerificationRepository.save(verification);
				});
	}

}
