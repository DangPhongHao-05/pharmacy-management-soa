export function normalizeRole(role?: string | null): string {
  if (!role) return "";
  const normalized = role.trim().toUpperCase();
  return normalized.startsWith("ROLE_") ? normalized.slice(5) : normalized;
}

export function isManagerRole(role?: string | null): boolean {
  return normalizeRole(role) === "MANAGER";
}
