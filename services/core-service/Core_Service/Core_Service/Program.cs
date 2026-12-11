using Core_Service.Data;
using Core_Service.Interfaces.Repositories;
using Core_Service.Interfaces.Services;
using Core_Service.Repositories;
using Core_Service.Services;
using Microsoft.EntityFrameworkCore;
using Core_Service.Middlewares;
using Core_Service.GrpcServices;

var builder = WebApplication.CreateBuilder(args);

// 1. Đăng ký kết nối PostgreSQL (Supabase)
var connectionString = builder.Configuration.GetConnectionString("Supabase");
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseNpgsql(connectionString));

// --- THÊM CẤU HÌNH CORS ---
builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowFrontend", policy =>
    {
        policy.SetIsOriginAllowed(origin =>
        {
            if (string.IsNullOrWhiteSpace(origin)) return false;
            var uri = new Uri(origin);
            return uri.Host == "localhost" || uri.Host == "127.0.0.1";
        })
              .AllowAnyHeader()
              .AllowAnyMethod()
              .AllowCredentials();
    });
});
// ----------------------------------

builder.Services.AddGrpc();
// Add services to the container.
builder.Services.AddControllers();
builder.Services.AddOpenApi();

// 2. Đăng ký Repositories & Services
builder.Services.AddScoped<IImportRepository, ImportRepository>();
builder.Services.AddScoped<IImportService, ImportService>();

builder.Services.AddScoped<ISupplierRepository, SupplierRepository>();
builder.Services.AddScoped<ISupplierService, SupplierService>();

builder.Services.AddScoped<IMedicineCategoryRepository, MedicineCategoryRepository>();
builder.Services.AddScoped<IMedicineCategoryService, MedicineCategoryService>();

builder.Services.AddScoped<IMedicineRepository, MedicineRepository>();
builder.Services.AddScoped<IMedicineService, MedicineService>();
builder.Services.AddScoped<IInventoryRepository, InventoryRepository>();
builder.Services.AddScoped<IInventoryService, InventoryService>();

builder.Services.AddScoped<IUnitConversionRepository, UnitConversionRepository>();
builder.Services.AddScoped<IUnitConversionService, UnitConversionService>();

var app = builder.Build();

// Đăng ký Middleware bắt lỗi toàn cục
app.UseMiddleware<ExceptionMiddleware>();

// --- KÍCH HOẠT CORS (Đặt trước UseAuthorization và MapControllers) ---
app.UseCors("AllowFrontend");
// ---------------------------------------------------------------------

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

//app.UseHttpsRedirection();

app.UseAuthorization();

app.MapControllers();

// Đăng ký endpoint gRPC
app.MapGrpcService<InventoryGrpcService>();

app.Run();
