import { BrowserRouter, Routes, Route, Navigate, Link } from "react-router";
import { LinkAdapterProvider, ToastProvider } from "@/components/lg";
import HomePage from "./features/home/pages/HomePage";
import SignInPage from "./features/auth/pages/SignInPage";
import SignUpPage from "./features/auth/pages/SignUpPage";
import OAuth2RedirectPage from "./features/auth/pages/OAuth2RedirectPage";
import { ProtectedRoute } from "./routes/ProtectedRoute";
import { AuthProvider } from "./features/auth/context/AuthContext";

function App() {
  return (
    <AuthProvider>
      <BrowserRouter>
        <LinkAdapterProvider component={({ href, ...p }) => <Link to={href} {...p} />}>
          <ToastProvider>
            <Routes>
              {/* Public Routes */}
              <Route path="/signin" element={<SignInPage />} />
              <Route path="/signup" element={<SignUpPage />} />
              <Route path="/oauth2-signin-redirect" element={<OAuth2RedirectPage />} />

              {/* Shared App Shell keeps HomePage, Sidebar and Header mounted across views */}
              <Route
                element={
                  <ProtectedRoute>
                    <HomePage />
                  </ProtectedRoute>
                }
              >
                <Route path="/" element={null} />
                <Route path="/pos" element={null} />
                <Route path="/customers" element={null} />
                <Route path="/medicines" element={null} />
                <Route path="/imports" element={null} />
                <Route path="/alerts" element={null} />
                <Route path="/suppliers" element={null} />
                <Route path="/employees" element={null} />
                <Route path="/reports" element={null} />
                <Route path="/profile" element={null} />
                <Route path="/settings" element={null} />
              </Route>

              {/* Điều hướng các đường dẫn không tồn tại */}
              <Route path="*" element={<Navigate to="/" replace />} />
            </Routes>
          </ToastProvider>
        </LinkAdapterProvider>
      </BrowserRouter>
    </AuthProvider>
  );
}

export default App;
