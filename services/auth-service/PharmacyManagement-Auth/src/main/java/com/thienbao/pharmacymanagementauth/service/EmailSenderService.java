package com.thienbao.pharmacymanagementauth.service;

import com.thienbao.pharmacymanagementauth.exception.entity.GlobalException;
import jakarta.mail.MessagingException;
import jakarta.mail.internet.MimeMessage;
import lombok.AccessLevel;
import lombok.RequiredArgsConstructor;
import lombok.experimental.FieldDefaults;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;

@FieldDefaults(level = AccessLevel.PRIVATE)
@RequiredArgsConstructor
@Service
public class EmailSenderService {

	private static final Logger log = LoggerFactory.getLogger(EmailSenderService.class);

	final JavaMailSender mailSender;

	@Value("${spring.mail.username:}")
	String fromEmail;

	public void sendVerificationOtpEmail(String toEmail, String code, String displayName) {
		if (fromEmail == null || fromEmail.trim().isEmpty()) {
			log.error("[EMAIL ERROR] Chưa cấu hình spring.mail.username (MAIL_USERNAME)");
			throw new GlobalException(
					GlobalException.Type.INTERNAL_SERVER_ERROR,
					"Hệ thống chưa được cấu hình tài khoản gửi email (thiếu biến môi trường MAIL_USERNAME / MAIL_PASSWORD)"
			);
		}

		try {
			MimeMessage mimeMessage = mailSender.createMimeMessage();
			MimeMessageHelper helper = new MimeMessageHelper(
					mimeMessage,
					MimeMessageHelper.MULTIPART_MODE_MIXED_RELATED,
					StandardCharsets.UTF_8.name()
			);

			helper.setFrom(fromEmail, "PharmacySOA - Quản lý Nhà thuốc");
			helper.setTo(toEmail);
			helper.setSubject("Mã xác thực email tài khoản PharmacySOA: " + code);

			String safeName = (displayName != null && !displayName.trim().isEmpty())
					? displayName.trim()
					: "Quý người dùng";

			String htmlContent = buildHtmlEmailTemplate(safeName, code);
			helper.setText(htmlContent, true);

			mailSender.send(mimeMessage);
			log.info("[EMAIL SUCCESS] Đã gửi mã xác thực thành công tới {}", toEmail);
		} catch (MessagingException e) {
			log.error("[EMAIL ERROR] Lỗi tạo thông điệp email gửi tới {}: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể khởi tạo email xác thực: " + e.getMessage());
		} catch (Exception e) {
			log.error("[EMAIL ERROR] Gửi email xác thực tới {} thất bại: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể gửi email xác thực qua máy chủ SMTP: " + e.getMessage());
		}
	}

	public void sendTwoFactorOtpEmail(String toEmail, String code, String displayName) {
		if (fromEmail == null || fromEmail.trim().isEmpty()) {
			log.error("[EMAIL ERROR] Chưa cấu hình spring.mail.username (MAIL_USERNAME)");
			throw new GlobalException(
					GlobalException.Type.INTERNAL_SERVER_ERROR,
					"Hệ thống chưa được cấu hình tài khoản gửi email (thiếu biến môi trường MAIL_USERNAME / MAIL_PASSWORD)"
			);
		}

		try {
			MimeMessage mimeMessage = mailSender.createMimeMessage();
			MimeMessageHelper helper = new MimeMessageHelper(
					mimeMessage,
					MimeMessageHelper.MULTIPART_MODE_MIXED_RELATED,
					StandardCharsets.UTF_8.name()
			);

			helper.setFrom(fromEmail, "PharmacySOA - Quản lý Nhà thuốc");
			helper.setTo(toEmail);
			helper.setSubject("Mã xác thực đăng nhập (2FA) PharmacySOA: " + code);

			String safeName = (displayName != null && !displayName.trim().isEmpty())
					? displayName.trim()
					: "Quý người dùng";

			String htmlContent = buildTwoFactorHtmlEmailTemplate(safeName, code);
			helper.setText(htmlContent, true);

			mailSender.send(mimeMessage);
			log.info("[EMAIL SUCCESS] Đã gửi mã 2FA thành công tới {}", toEmail);
		} catch (MessagingException e) {
			log.error("[EMAIL ERROR] Lỗi tạo thông điệp email 2FA gửi tới {}: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể khởi tạo email xác thực 2FA: " + e.getMessage());
		} catch (Exception e) {
			log.error("[EMAIL ERROR] Gửi email 2FA tới {} thất bại: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể gửi email xác thực 2FA qua máy chủ SMTP: " + e.getMessage());
		}
	}

	public void sendEnableTwoFactorOtpEmail(String toEmail, String code, String displayName) {
		if (fromEmail == null || fromEmail.trim().isEmpty()) {
			log.error("[EMAIL ERROR] Chưa cấu hình spring.mail.username (MAIL_USERNAME)");
			throw new GlobalException(
					GlobalException.Type.INTERNAL_SERVER_ERROR,
					"Hệ thống chưa được cấu hình tài khoản gửi email (thiếu biến môi trường MAIL_USERNAME / MAIL_PASSWORD)"
			);
		}

		try {
			MimeMessage mimeMessage = mailSender.createMimeMessage();
			MimeMessageHelper helper = new MimeMessageHelper(
					mimeMessage,
					MimeMessageHelper.MULTIPART_MODE_MIXED_RELATED,
					StandardCharsets.UTF_8.name()
			);

			helper.setFrom(fromEmail, "PharmacySOA - Quản lý Nhà thuốc");
			helper.setTo(toEmail);
			helper.setSubject("Mã xác nhận bật xác thực 2 yếu tố (2FA) PharmacySOA: " + code);

			String safeName = (displayName != null && !displayName.trim().isEmpty())
					? displayName.trim()
					: "Quý người dùng";

			String htmlContent = buildEnableTwoFactorHtmlEmailTemplate(safeName, code);
			helper.setText(htmlContent, true);

			mailSender.send(mimeMessage);
			log.info("[EMAIL SUCCESS] Đã gửi mã xác nhận bật 2FA thành công tới {}", toEmail);
		} catch (MessagingException e) {
			log.error("[EMAIL ERROR] Lỗi tạo thông điệp email bật 2FA gửi tới {}: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể khởi tạo email xác nhận bật 2FA: " + e.getMessage());
		} catch (Exception e) {
			log.error("[EMAIL ERROR] Gửi email bật 2FA tới {} thất bại: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể gửi email xác nhận bật 2FA qua máy chủ SMTP: " + e.getMessage());
		}
	}

	public void sendDisableTwoFactorOtpEmail(String toEmail, String code, String displayName) {
		if (fromEmail == null || fromEmail.trim().isEmpty()) {
			log.error("[EMAIL ERROR] Chưa cấu hình spring.mail.username (MAIL_USERNAME)");
			throw new GlobalException(
					GlobalException.Type.INTERNAL_SERVER_ERROR,
					"Hệ thống chưa được cấu hình tài khoản gửi email (thiếu biến môi trường MAIL_USERNAME / MAIL_PASSWORD)"
			);
		}

		try {
			MimeMessage mimeMessage = mailSender.createMimeMessage();
			MimeMessageHelper helper = new MimeMessageHelper(
					mimeMessage,
					MimeMessageHelper.MULTIPART_MODE_MIXED_RELATED,
					StandardCharsets.UTF_8.name()
			);

			helper.setFrom(fromEmail, "PharmacySOA - Quản lý Nhà thuốc");
			helper.setTo(toEmail);
			helper.setSubject("Mã xác nhận tắt xác thực 2 yếu tố (2FA) PharmacySOA: " + code);

			String safeName = (displayName != null && !displayName.trim().isEmpty())
					? displayName.trim()
					: "Quý người dùng";

			String htmlContent = buildDisableTwoFactorHtmlEmailTemplate(safeName, code);
			helper.setText(htmlContent, true);

			mailSender.send(mimeMessage);
			log.info("[EMAIL SUCCESS] Đã gửi mã xác nhận tắt 2FA thành công tới {}", toEmail);
		} catch (MessagingException e) {
			log.error("[EMAIL ERROR] Lỗi tạo thông điệp email tắt 2FA gửi tới {}: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể khởi tạo email xác nhận tắt 2FA: " + e.getMessage());
		} catch (Exception e) {
			log.error("[EMAIL ERROR] Gửi email tắt 2FA tới {} thất bại: {}", toEmail, e.getMessage(), e);
			throw new GlobalException(GlobalException.Type.INTERNAL_SERVER_ERROR, "Không thể gửi email xác nhận tắt 2FA qua máy chủ SMTP: " + e.getMessage());
		}
	}

	private String buildDisableTwoFactorHtmlEmailTemplate(String displayName, String code) {
		return """
			<!DOCTYPE html>
			<html lang="vi">
			<head>
			    <meta charset="UTF-8">
			    <meta name="viewport" content="width=device-width, initial-scale=1.0">
			    <title>Mã xác nhận tắt xác thực 2 yếu tố (2FA)</title>
			</head>
			<body style="margin: 0; padding: 0; background-color: #f1f5f9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: #1e293b;">
			    <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="padding: 30px 10px;">
			        <tr>
			            <td align="center">
			                <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="max-width: 560px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.05), 0 2px 4px -2px rgba(0, 0, 0, 0.05); border: 1px solid #e2e8f0;">
			                    <!-- Header -->
			                    <tr>
			                        <td style="background: linear-gradient(135deg, #059669 0%%, #0f766e 100%%); padding: 28px 32px; text-align: left;">
			                            <div style="font-size: 20px; font-weight: 800; color: #ffffff; letter-spacing: -0.5px;">
			                                Pharmacy<span style="color: #a7f3d0;">SOA</span>
			                            </div>
			                            <div style="font-size: 11px; color: #d1fae5; text-transform: uppercase; letter-spacing: 1px; margin-top: 4px; font-weight: 600;">
			                                Tắt Xác Thực Hai Yếu Tố (2FA)
			                            </div>
			                        </td>
			                    </tr>
			                    <!-- Body -->
			                    <tr>
			                        <td style="padding: 36px 32px;">
			                            <h1 style="margin: 0 0 16px; font-size: 20px; font-weight: 700; color: #0f172a;">
			                                Xác nhận tắt xác thực 2 yếu tố (2FA)
			                            </h1>
			                            <p style="margin: 0 0 20px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Xin chào <strong>%s</strong>,
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Bạn vừa yêu cầu <strong>tắt xác thực 2 yếu tố (2FA)</strong> qua email cho tài khoản <strong>PharmacySOA</strong>. Vui lòng nhập mã xác nhận dưới đây để hoàn tất:
			                            </p>
			                            <!-- OTP Code Box -->
			                            <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="margin: 28px 0;">
			                                <tr>
			                                    <td align="center" style="background-color: #fef2f2; border: 2px dashed #dc2626; border-radius: 12px; padding: 18px 24px;">
			                                        <div style="font-size: 12px; font-weight: 600; color: #b91c1c; text-transform: uppercase; letter-spacing: 1px; margin-bottom: 6px;">
			                                            Mã xác nhận tắt 2FA
			                                        </div>
			                                        <div style="font-family: 'SF Mono', Consolas, Monaco, monospace; font-size: 36px; font-weight: 800; color: #991b1b; letter-spacing: 8px;">
			                                            %s
			                                        </div>
			                                    </td>
			                                </tr>
			                            </table>
			                            <!-- Expiry Notice -->
			                            <p style="margin: 0 0 12px; font-size: 13px; color: #64748b; line-height: 20px;">
			                                Mã xác nhận này có hiệu lực trong vòng <strong>5 phút</strong> kể từ thời điểm gửi.
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 13px; color: #dc2626; line-height: 20px;">
			                                Tuyệt đối không chia sẻ mã này cho bất kỳ ai. Nếu bạn không thực hiện yêu cầu này, hãy bỏ qua email và đổi mật khẩu ngay lập tức.
			                            </p>
			                            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 28px 0;" />
			                            <p style="margin: 0; font-size: 12px; color: #94a3b8; line-height: 18px;">
			                                Email này được gửi tự động từ hệ thống bảo mật PharmacySOA.
			                            </p>
			                        </td>
			                    </tr>
			                    <!-- Footer -->
			                    <tr>
			                        <td style="background-color: #f8fafc; border-top: 1px solid #e2e8f0; padding: 20px 32px; text-align: center; font-size: 11px; color: #94a3b8;">
			                            © 2026 PharmacySOA Management System. Mọi quyền được bảo lưu.
			                        </td>
			                    </tr>
			                </table>
			            </td>
			        </tr>
			    </table>
			</body>
			</html>
		""".formatted(displayName, code);
	}

	private String buildEnableTwoFactorHtmlEmailTemplate(String displayName, String code) {
		return """
			<!DOCTYPE html>
			<html lang="vi">
			<head>
			    <meta charset="UTF-8">
			    <meta name="viewport" content="width=device-width, initial-scale=1.0">
			    <title>Mã xác nhận bật xác thực 2 yếu tố (2FA)</title>
			</head>
			<body style="margin: 0; padding: 0; background-color: #f1f5f9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: #1e293b;">
			    <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="padding: 30px 10px;">
			        <tr>
			            <td align="center">
			                <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="max-width: 560px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.05), 0 2px 4px -2px rgba(0, 0, 0, 0.05); border: 1px solid #e2e8f0;">
			                    <!-- Header -->
			                    <tr>
			                        <td style="background: linear-gradient(135deg, #059669 0%%, #0f766e 100%%); padding: 28px 32px; text-align: left;">
			                            <div style="font-size: 20px; font-weight: 800; color: #ffffff; letter-spacing: -0.5px;">
			                                Pharmacy<span style="color: #a7f3d0;">SOA</span>
			                            </div>
			                            <div style="font-size: 11px; color: #d1fae5; text-transform: uppercase; letter-spacing: 1px; margin-top: 4px; font-weight: 600;">
			                                Kích Hoạt Xác Thực Hai Yếu Tố (2FA)
			                            </div>
			                        </td>
			                    </tr>
			                    <!-- Body -->
			                    <tr>
			                        <td style="padding: 36px 32px;">
			                            <h1 style="margin: 0 0 16px; font-size: 20px; font-weight: 700; color: #0f172a;">
			                                Xác nhận bật xác thực 2 yếu tố (2FA)
			                            </h1>
			                            <p style="margin: 0 0 20px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Xin chào <strong>%s</strong>,
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Bạn vừa yêu cầu <strong>bật xác thực 2 yếu tố (2FA)</strong> qua email cho tài khoản <strong>PharmacySOA</strong>. Vui lòng nhập mã xác nhận dưới đây để kích hoạt:
			                            </p>
			                            <!-- OTP Code Box -->
			                            <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="margin: 28px 0;">
			                                <tr>
			                                    <td align="center" style="background-color: #ecfdf5; border: 2px dashed #059669; border-radius: 12px; padding: 18px 24px;">
			                                        <div style="font-size: 12px; font-weight: 600; color: #047857; text-transform: uppercase; letter-spacing: 1px; margin-bottom: 6px;">
			                                            Mã xác nhận bật 2FA
			                                        </div>
			                                        <div style="font-family: 'SF Mono', Consolas, Monaco, monospace; font-size: 36px; font-weight: 800; color: #065f46; letter-spacing: 8px;">
			                                            %s
			                                        </div>
			                                    </td>
			                                </tr>
			                            </table>
			                            <!-- Expiry Notice -->
			                            <p style="margin: 0 0 12px; font-size: 13px; color: #64748b; line-height: 20px;">
			                                Mã xác nhận này có hiệu lực trong vòng <strong>5 phút</strong> kể từ thời điểm gửi.
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 13px; color: #dc2626; line-height: 20px;">
			                                Tuyệt đối không chia sẻ mã này cho bất kỳ ai. Nếu bạn không thực hiện yêu cầu này, hãy bỏ qua email và kiểm tra bảo mật tài khoản.
			                            </p>
			                            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 28px 0;" />
			                            <p style="margin: 0; font-size: 12px; color: #94a3b8; line-height: 18px;">
			                                Email này được gửi tự động từ hệ thống bảo mật PharmacySOA.
			                            </p>
			                        </td>
			                    </tr>
			                    <!-- Footer -->
			                    <tr>
			                        <td style="background-color: #f8fafc; border-top: 1px solid #e2e8f0; padding: 20px 32px; text-align: center; font-size: 11px; color: #94a3b8;">
			                            © 2026 PharmacySOA Management System. Mọi quyền được bảo lưu.
			                        </td>
			                    </tr>
			                </table>
			            </td>
			        </tr>
			    </table>
			</body>
			</html>
		""".formatted(displayName, code);
	}

	private String buildTwoFactorHtmlEmailTemplate(String displayName, String code) {
		return """
			<!DOCTYPE html>
			<html lang="vi">
			<head>
			    <meta charset="UTF-8">
			    <meta name="viewport" content="width=device-width, initial-scale=1.0">
			    <title>Mã xác thực đăng nhập 2FA</title>
			</head>
			<body style="margin: 0; padding: 0; background-color: #f1f5f9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: #1e293b;">
			    <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="padding: 30px 10px;">
			        <tr>
			            <td align="center">
			                <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="max-width: 560px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.05), 0 2px 4px -2px rgba(0, 0, 0, 0.05); border: 1px solid #e2e8f0;">
			                    <!-- Header -->
			                    <tr>
			                        <td style="background: linear-gradient(135deg, #059669 0%%, #0f766e 100%%); padding: 28px 32px; text-align: left;">
			                            <div style="font-size: 20px; font-weight: 800; color: #ffffff; letter-spacing: -0.5px;">
			                                Pharmacy<span style="color: #a7f3d0;">SOA</span>
			                            </div>
			                            <div style="font-size: 11px; color: #d1fae5; text-transform: uppercase; letter-spacing: 1px; margin-top: 4px; font-weight: 600;">
			                                Xác Thực Hai Yếu Tố (2FA)
			                            </div>
			                        </td>
			                    </tr>
			                    <!-- Body -->
			                    <tr>
			                        <td style="padding: 36px 32px;">
			                            <h1 style="margin: 0 0 16px; font-size: 20px; font-weight: 700; color: #0f172a;">
			                                Mã xác thực đăng nhập
			                            </h1>
			                            <p style="margin: 0 0 20px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Xin chào <strong>%s</strong>,
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Có một yêu cầu đăng nhập vào tài khoản <strong>PharmacySOA</strong> của bạn. Vui lòng nhập mã xác thực 2 yếu tố dưới đây để hoàn tất đăng nhập:
			                            </p>
			                            <!-- OTP Code Box -->
			                            <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="margin: 28px 0;">
			                                <tr>
			                                    <td align="center" style="background-color: #ecfdf5; border: 2px dashed #059669; border-radius: 12px; padding: 18px 24px;">
			                                        <div style="font-size: 12px; font-weight: 600; color: #047857; text-transform: uppercase; letter-spacing: 1px; margin-bottom: 6px;">
			                                            Mã đăng nhập 2FA của bạn
			                                        </div>
			                                        <div style="font-family: 'SF Mono', Consolas, Monaco, monospace; font-size: 36px; font-weight: 800; color: #065f46; letter-spacing: 8px;">
			                                            %s
			                                        </div>
			                                    </td>
			                                </tr>
			                            </table>
			                            <!-- Expiry Notice -->
			                            <p style="margin: 0 0 12px; font-size: 13px; color: #64748b; line-height: 20px;">
			                                Mã xác thực này có hiệu lực trong vòng <strong>5 phút</strong> kể từ thời điểm gửi.
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 13px; color: #dc2626; line-height: 20px;">
			                                Tuyệt đối không chia sẻ mã này cho bất kỳ ai. Nếu bạn không thực hiện đăng nhập, vui lòng đổi mật khẩu ngay lập tức.
			                            </p>
			                            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 28px 0;" />
			                            <p style="margin: 0; font-size: 12px; color: #94a3b8; line-height: 18px;">
			                                Email này được gửi tự động từ hệ thống bảo mật PharmacySOA.
			                            </p>
			                        </td>
			                    </tr>
			                    <!-- Footer -->
			                    <tr>
			                        <td style="background-color: #f8fafc; border-top: 1px solid #e2e8f0; padding: 20px 32px; text-align: center; font-size: 11px; color: #94a3b8;">
			                            © 2026 PharmacySOA Management System. Mọi quyền được bảo lưu.
			                        </td>
			                    </tr>
			                </table>
			            </td>
			        </tr>
			    </table>
			</body>
			</html>
		""".formatted(displayName, code);
	}

	private String buildHtmlEmailTemplate(String displayName, String code) {
		return """
			<!DOCTYPE html>
			<html lang="vi">
			<head>
			    <meta charset="UTF-8">
			    <meta name="viewport" content="width=device-width, initial-scale=1.0">
			    <title>Mã xác thực email</title>
			</head>
			<body style="margin: 0; padding: 0; background-color: #f1f5f9; font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; color: #1e293b;">
			    <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="padding: 30px 10px;">
			        <tr>
			            <td align="center">
			                <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="max-width: 560px; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.05), 0 2px 4px -2px rgba(0, 0, 0, 0.05); border: 1px solid #e2e8f0;">
			                    <!-- Header -->
			                    <tr>
			                        <td style="background: linear-gradient(135deg, #059669 0%%, #0f766e 100%%); padding: 28px 32px; text-align: left;">
			                            <div style="font-size: 20px; font-weight: 800; color: #ffffff; letter-spacing: -0.5px;">
			                                Pharmacy<span style="color: #a7f3d0;">SOA</span>
			                            </div>
			                            <div style="font-size: 11px; color: #d1fae5; text-transform: uppercase; letter-spacing: 1px; margin-top: 4px; font-weight: 600;">
			                                Hệ Thống Quản Lý Nhà Thuốc
			                            </div>
			                        </td>
			                    </tr>
			                    <!-- Body -->
			                    <tr>
			                        <td style="padding: 36px 32px;">
			                            <h1 style="margin: 0 0 16px; font-size: 20px; font-weight: 700; color: #0f172a;">
			                                Xác thực địa chỉ email
			                            </h1>
			                            <p style="margin: 0 0 20px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Xin chào <strong>%s</strong>,
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 14px; line-height: 22px; color: #475569;">
			                                Bạn vừa thực hiện thao tác liên kết hoặc xác thực địa chỉ email này cho tài khoản của bạn trên hệ thống <strong>PharmacySOA</strong>. Vui lòng sử dụng mã xác thực dưới đây để hoàn tất:
			                            </p>
			                            <!-- OTP Code Box -->
			                            <table border="0" cellpadding="0" cellspacing="0" width="100%%" style="margin: 28px 0;">
			                                <tr>
			                                    <td align="center" style="background-color: #ecfdf5; border: 2px dashed #059669; border-radius: 12px; padding: 18px 24px;">
			                                        <div style="font-size: 12px; font-weight: 600; color: #047857; text-transform: uppercase; letter-spacing: 1px; margin-bottom: 6px;">
			                                            Mã OTP của bạn
			                                        </div>
			                                        <div style="font-family: 'SF Mono', Consolas, Monaco, monospace; font-size: 36px; font-weight: 800; color: #065f46; letter-spacing: 8px;">
			                                            %s
			                                        </div>
			                                    </td>
			                                </tr>
			                            </table>
			                            <!-- Expiry Notice -->
			                            <p style="margin: 0 0 12px; font-size: 13px; color: #64748b; line-height: 20px;">
			                                Mã xác thực này có hiệu lực trong vòng <strong>15 phút</strong> kể từ thời điểm gửi.
			                            </p>
			                            <p style="margin: 0 0 24px; font-size: 13px; color: #dc2626; line-height: 20px;">
			                                Tuyệt đối không chia sẻ mã này cho bất kỳ ai để bảo vệ quyền riêng tư và an toàn tài khoản.
			                            </p>
			                            <hr style="border: none; border-top: 1px solid #e2e8f0; margin: 28px 0;" />
			                            <p style="margin: 0; font-size: 12px; color: #94a3b8; line-height: 18px;">
			                                Nếu bạn không thực hiện yêu cầu này, bạn có thể yên tâm bỏ qua email này. Tài khoản của bạn vẫn được an toàn.
			                            </p>
			                        </td>
			                    </tr>
			                    <!-- Footer -->
			                    <tr>
			                        <td style="background-color: #f8fafc; border-top: 1px solid #e2e8f0; padding: 20px 32px; text-align: center; font-size: 11px; color: #94a3b8;">
			                            © 2026 PharmacySOA Management System. Mọi quyền được bảo lưu.
			                        </td>
			                    </tr>
			                </table>
			            </td>
			        </tr>
			    </table>
			</body>
			</html>
		""".formatted(displayName, code);
	}

}
