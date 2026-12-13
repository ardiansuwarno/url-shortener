# syntax=docker/dockerfile:1

# --- Stage 1: Build & Publish ---
FROM mcr.microsoft.com/dotnet/sdk:10.0-alpine AS build
WORKDIR /src

# Nur Projektdatei kopieren -> NuGet-Restore bleibt bei reinen Code-Änderungen gecacht
COPY *.csproj ./
RUN dotnet restore

# Quellcode kopieren und Release-Build ohne AppHost erstellen
COPY . .
RUN dotnet publish -c Release --no-restore -o /app/publish /p:UseAppHost=false

# --- Stage 2: Minimale Alpine-Runtime ---
FROM mcr.microsoft.com/dotnet/aspnet:10.0-alpine AS final
WORKDIR /app

# Eingebauter Non-Root-Benutzer der offiziellen .NET-Images (UID 1654)
USER $APP_UID

COPY --from=build --chown=$APP_UID:$APP_UID /app/publish .

EXPOSE 8080
ENV ASPNETCORE_HTTP_PORTS=8080

# BusyBox-wget ist in Alpine vorinstalliert; 127.0.0.1 vermeidet IPv6-Auflösungsprobleme
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://127.0.0.1:8080/healthz || exit 1

ENTRYPOINT ["dotnet", "UrlShortener.dll"]