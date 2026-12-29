import React, { createContext, useContext, useState, useEffect, useCallback } from "react";
import { ACCESS_TOKEN, REFRESH_TOKEN } from "../../../constants/StorageKey";
import type { SignInRequest, SignInResult, UserProfile } from "../types/AuthType";
import { AuthApi } from "../api/AuthApi";
import { tokenStorage } from "../../../utils/TokenStorage";
import { clearQueryCache } from "../../../lib/queryCache";

interface AuthContextType {
    user: UserProfile | null;
    isInitializing: boolean;
    signin: (credentials: SignInRequest) => Promise<SignInResult>;
    verifyTwoFactorSignIn: (challengeToken: string, code: string) => Promise<UserProfile>;
    loginWithTokens: (accessToken: string, refreshToken: string) => Promise<UserProfile>;
    signout: () => Promise<void>;
    updateUser: (updatedUser: UserProfile) => void;
    refreshUserProfile: () => Promise<UserProfile>;
}

const AuthContext = createContext<AuthContextType | null>(null);

export const AuthProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
    const [user, setUser] = useState<UserProfile | null>(null);
    const [isInitializing, setIsInitializing] = useState<boolean>(true);

    const fetchUserProfile = useCallback(async () => {
        const response = await AuthApi.getCurrentUser();
        setUser(response.data);
        return response.data;
    }, []);

    useEffect(() => {
        const initAuth = async () => {
            const hasToken =
                Boolean(localStorage.getItem(ACCESS_TOKEN)) ||
                Boolean(localStorage.getItem(REFRESH_TOKEN));

            if (!hasToken) {
                setIsInitializing(false);
                return;
            }

            try {
                // GET /api/auth/user validates access token directly (and refreshes on 401 via HttpService)
                await fetchUserProfile();
            } catch {
                setUser(null);
            } finally {
                setIsInitializing(false);
            }
        };

        initAuth();

        const handleLogoutEvent = () => {
            clearQueryCache();
            setUser(null);
        };
        window.addEventListener("auth:logout", handleLogoutEvent);
        return () => window.removeEventListener("auth:logout", handleLogoutEvent);
    }, [fetchUserProfile]);

    // Luồng khi nhấn nút Đăng nhập ở trang Login
    const signin = async (credentials: SignInRequest): Promise<SignInResult> => {
        const { data } = await AuthApi.signIn(credentials);

        if (data.requires_two_factor && data.challenge_token) {
            return {
                requiresTwoFactor: true,
                challengeToken: data.challenge_token,
                maskedEmail: data.masked_email,
            };
        }

        if (!data.access_token || !data.refresh_token) {
            throw new Error("Phản hồi đăng nhập không hợp lệ.");
        }

        // Lưu 2 token vào localStorage
        localStorage.setItem(ACCESS_TOKEN, data.access_token);
        localStorage.setItem(REFRESH_TOKEN, data.refresh_token);

        // Gọi API lấy thông tin user và lưu lại dùng chung cho phiên
        const profile = await fetchUserProfile();
        return { requiresTwoFactor: false, user: profile };
    };

    const verifyTwoFactorSignIn = async (
        challengeToken: string,
        code: string
    ): Promise<UserProfile> => {
        const { data } = await AuthApi.verifyTwoFactorSignIn({
            challenge_token: challengeToken,
            code,
        });

        if (!data.access_token || !data.refresh_token) {
            throw new Error("Phản hồi xác thực 2 yếu tố không hợp lệ.");
        }

        localStorage.setItem(ACCESS_TOKEN, data.access_token);
        localStorage.setItem(REFRESH_TOKEN, data.refresh_token);
        return await fetchUserProfile();
    };

    // Luồng khi đăng nhập bằng OAuth (Google, Mezon) sau khi nhận được tokens
    const loginWithTokens = useCallback(async (accessToken: string, refreshToken: string): Promise<UserProfile> => {
        localStorage.setItem(ACCESS_TOKEN, accessToken);
        localStorage.setItem(REFRESH_TOKEN, refreshToken);
        return await fetchUserProfile();
    }, [fetchUserProfile]);

    const signout = useCallback(async (): Promise<void> => {
		try {
			await AuthApi.signOut();
		} catch {
			// Bỏ qua lỗi nếu API logout thất bại
		} finally {
			// 1. Xóa sạch cả ACCESS_TOKEN và REFRESH_TOKEN trong localStorage
			tokenStorage.clearTokens();
			clearQueryCache();

			// 2. Xóa thông tin user đang lưu trong phiên (state)
			setUser(null);
		}
	}, []);

    const updateUser = useCallback((updatedUser: UserProfile) => {
        setUser(updatedUser);
    }, []);

    return (
        <AuthContext.Provider value={{ user, isInitializing, signin, verifyTwoFactorSignIn, loginWithTokens, signout, updateUser, refreshUserProfile: fetchUserProfile }}>
            {children}
        </AuthContext.Provider>
    );
};

// eslint-disable-next-line react-refresh/only-export-components
export const useAuth = () => {
    const context = useContext(AuthContext);
    if (!context) {
        throw new Error("useAuth phải được sử dụng bên trong AuthProvider");
    }
    return context;
};