package com.thienbao.pharmacymanagementgateway.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.annotation.JsonPropertyOrder;
import com.thienbao.pharmacymanagementgateway.annotation.DTO;
import com.thienbao.pharmacymanagementgateway.constant.DateTimeConstant;
import com.thienbao.pharmacymanagementgateway.constant.WarningConstant;
import lombok.AccessLevel;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.experimental.FieldDefaults;

import java.time.Instant;

@JsonPropertyOrder(value = {
		"success",
		"code",
		"message",
		"data",
		"time"
})
@JsonInclude(value = JsonInclude.Include.NON_NULL)
@FieldDefaults(level = AccessLevel.PRIVATE)
@Setter
@Getter
@Builder
@NoArgsConstructor
@AllArgsConstructor
@DTO
public final class ResponseDTO<Data> {

	@JsonProperty(value = "success")
	Boolean success;

	@Builder.Default
	@JsonProperty(value = "code")
	Integer code = 200;

	@JsonProperty(value = "message")
	String message;

	@JsonProperty(value = "data")
	Data data;

	@Builder.Default
	@JsonFormat(pattern = DateTimeConstant.PATTERN_FULL_DATETIME, timezone = DateTimeConstant.TIMEZONE)
	@JsonProperty(value = "time")
	Instant timestamp = Instant.now();

	public static <Data> ResponseDTO<Data> fail(
			Integer code,
			String message
	) {
		return ResponseDTO.<Data>builder()
				.success(false)
				.code(code)
				.message(message)
				.build();
	}

	@SuppressWarnings(value = {WarningConstant.UNUSED})
	public static <Data> ResponseDTO<Data> ok(String message) {
		return ResponseDTO.<Data>builder()
				.success(true)
				.code(200)
				.message(message)
				.build();
	}

	public static <Data> ResponseDTO<Data> ok(
			String message,
			Data data
	) {
		return ResponseDTO.<Data>builder()
				.success(true)
				.code(200)
				.message(message)
				.data(data)
				.build();
	}

}
