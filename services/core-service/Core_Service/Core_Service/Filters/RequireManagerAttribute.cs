using System.Security.Claims;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;

namespace Core_Service.Filters;

/// <summary>
/// Chỉ cho phép người dùng có vai trò MANAGER (đọc từ header X-User-Role do Gateway gắn xuống hoặc ClaimTypes.Role).
/// </summary>
[AttributeUsage(AttributeTargets.Class | AttributeTargets.Method)]
public sealed class RequireManagerAttribute : ActionFilterAttribute
{
    public override void OnActionExecuting(ActionExecutingContext context)
    {
        var rawRole = context.HttpContext.Request.Headers["X-User-Role"].FirstOrDefault()
            ?? context.HttpContext.User.FindFirst(ClaimTypes.Role)?.Value;

        var normalized = rawRole?.Trim().ToUpperInvariant();
        if (normalized != null && normalized.StartsWith("ROLE_", StringComparison.Ordinal))
        {
            normalized = normalized["ROLE_".Length..];
        }

        if (!string.Equals(normalized, "MANAGER", StringComparison.Ordinal))
        {
            context.Result = new ObjectResult(new
            {
                code = "FORBIDDEN",
                message = "Bạn không có quyền thực hiện thao tác này (yêu cầu quyền MANAGER)."
            })
            {
                StatusCode = StatusCodes.Status403Forbidden
            };
            return;
        }

        base.OnActionExecuting(context);
    }
}
