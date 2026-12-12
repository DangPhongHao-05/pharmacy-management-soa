# Stage 1: Build & Publish
FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src

COPY Core_Service.csproj ./
RUN dotnet restore Core_Service.csproj

COPY . ./
RUN dotnet publish Core_Service.csproj -c Release -o /app/publish --no-restore

# Stage 2: Runtime
FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS final
WORKDIR /app

# Clear default ASPNETCORE_HTTP_PORTS (8080) so Kestrel uses appsettings.json
# (RestApi on 5000 Http1 + GrpcApi on 5001 Http2).
ENV ASPNETCORE_HTTP_PORTS=""

COPY --from=build /app/publish ./

EXPOSE 5000
EXPOSE 5001

ENTRYPOINT ["dotnet", "Core_Service.dll"]
