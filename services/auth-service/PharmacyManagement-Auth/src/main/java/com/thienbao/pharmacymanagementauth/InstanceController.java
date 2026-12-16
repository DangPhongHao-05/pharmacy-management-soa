package com.thienbao.pharmacymanagementauth;

import lombok.AccessLevel;
import lombok.experimental.FieldDefaults;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.env.Environment;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@FieldDefaults(level = AccessLevel.PRIVATE, makeFinal = true)
@RestController
public class InstanceController {

	Environment environment;
	String instanceId;

	public InstanceController(
			Environment environment,
			@Value("${eureka.instance.instance-id:unknown}") String instanceId
	) {
		this.environment = environment;
		this.instanceId = instanceId;
	}

	@GetMapping("/api/auth/instance")
	public String getInstance() {
		String port = environment.getProperty(
				"local.server.port",
				environment.getProperty("server.port", "unknown")
		);
		return "Response from instance: " + instanceId + " (port: " + port + ")";
	}

}
