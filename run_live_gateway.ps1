$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$env:GOOGLE_APPLICATION_CREDENTIALS = "C:\keys\fall-detection-admin.json"

$gatewayArgs = @(
  "gateway/main.py",
  "--port", "COM3",
  "--baud", "9600",
  "--axis-map", "x,-z,y",
  "--tabletop-shake",
  "--tabletop-delta", "7.5",
  "--require-support",
  "--publisher", "firestore",
  "--credentials", "C:\keys\fall-detection-admin.json",
  "--device-id", "device_001",
  "--owner-uid", "NO4Ey79tOrMLsxFz3ZceXFFCNzA3",
  "--send-advisory",
  "--verbose"
)

if (Test-Path "C:\keys\smtp-config.ps1") {
  . "C:\keys\smtp-config.ps1"
  $gatewayArgs += "--enable-smtp-email"
  Write-Host "[SMTP] Loaded C:\keys\smtp-config.ps1 -> email alerts enabled."
}

& "C:\Users\Mayer_R\anaconda3\python.exe" @gatewayArgs
