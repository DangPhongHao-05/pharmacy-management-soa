export interface SignInRequest {
	username: string;
	password: string;
}

export interface SignInResponse {
	access_token?: string;
	refresh_token?: string;
	requires_two_factor?: boolean;
	challenge_token?: string;
	masked_email?: string;
}

export type SignInResult =
	| { requiresTwoFactor: false; user: UserProfile }
	| { requiresTwoFactor: true; challengeToken: string; maskedEmail?: string };

export interface SignUpRequest {
	username: string;
	password: string;
	display_name?: string;
	email?: string;
	avatar_url?: string;
}

export interface SignUpResponse {
	user_id: number;
	username: string;
}

export interface ExchangeOAuthCodeRequest {
	oauth_authorization_code: string;
}

export interface UserInfo {
	id: number;
	username: string;
	email: string;
}

export interface UserProfile {
	id: number;
	username: string;
	display_name: string;
	avatar_url: string;
	email: string;
	email_verified?: boolean;
	two_factor_enabled?: boolean;
	provider?: "INTERNAL" | "GOOGLE" | "MEZON" | string;
	provider_id?: string;
	role?: "MANAGER" | "STAFF" | string;
	status?: "ACTIVE" | "INACTIVE" | string;
	joined_at?: string;
}

export interface UpdateProfileRequest {
	display_name?: string;
	email?: string;
}

export interface ChangePasswordRequest {
	old_password: string;
	new_password: string;
}

export interface SendVerificationCodeRequest {
	email?: string;
}

export interface VerifyEmailRequest {
	code: string;
}

export interface UpdateTwoFactorRequest {
	enabled: boolean;
}

export interface VerifyTwoFactorSignInRequest {
	challenge_token: string;
	code: string;
}

export interface ResendTwoFactorSignInRequest {
	challenge_token: string;
}

export interface UserSession {
	session_id: string;
	device_name: string;
	ip_address: string;
	user_agent?: string;
	created_at?: string;
	last_active_at?: string;
	expires_at?: string;
	current: boolean;
}
