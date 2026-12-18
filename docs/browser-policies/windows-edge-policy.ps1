# Pre-grants Web Serial, WebHID and camera access for the Openterface USB app
# in Microsoft Edge on Windows. Run in an elevated PowerShell, then restart Edge
# and check edge://policy.
# Verified on Windows 11 23H2 with Edge 159.0.4402.55.
$base = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
if (-not (Test-Path $base)) { New-Item -Path $base -Force | Out-Null }

# Lists of strings and lists of dictionaries are stored as JSON strings.
$urls = '["http://localhost:4173","http://localhost:5173"]'
$dev  = '[{"devices":[{"vendorId":21325,"productId":8457}],"urls":["http://localhost:4173","http://localhost:5173"]}]'

Set-ItemProperty -Path $base -Name "SerialAllowAllPortsForUrls"   -Value $urls
Set-ItemProperty -Path $base -Name "WebHidAllowAllDevicesForUrls" -Value $urls
Set-ItemProperty -Path $base -Name "WebHidAllowDevicesForUrls"    -Value $dev
Set-ItemProperty -Path $base -Name "WebUsbAllowDevicesForUrls"    -Value $dev
Set-ItemProperty -Path $base -Name "VideoCaptureAllowedUrls"      -Value $urls

Get-ItemProperty -Path $base |
    Select-Object SerialAllowAllPortsForUrls, WebHidAllowAllDevicesForUrls,
                  WebHidAllowDevicesForUrls, WebUsbAllowDevicesForUrls,
                  VideoCaptureAllowedUrls | Format-List
