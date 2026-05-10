# Remove-ObsoleteDevices - Enterprise Device Decommissioning Automation

A comprehensive PowerShell automation framework for enterprise device decommissioning across hybrid Microsoft environments. This solution orchestrates the complete lifecycle of obsolete device removal from Microsoft Entra ID, on-premises Active Directory, Microsoft Intune, and Configuration Manager (SCCM).

## 📋 Overview

This project provides enterprise-grade device lifecycle management automation, integrating with ServiceNow for ticket tracking and compliance. It enables organizations to safely and efficiently decommission devices at scale while maintaining comprehensive audit trails.

### Key Features

- **Multi-Stage Device Removal**: Systematically disables and removes devices from all management systems
- **Cloud & On-Premises Integration**: Works seamlessly across Microsoft Entra ID, on-premises AD, Intune, and SCCM
- **ServiceNow Integration**: Full SCTASK ticket management and status tracking
- **Dual-Mode Operation**: 
  - **Simulation Mode** (default): Validate operations without making changes
  - **Destructive Mode**: Execute actual removals after validation
- **Comprehensive Logging**: Detailed audit trails for compliance and troubleshooting
- **Error Resilience**: Robust error handling with granular success/failure tracking
- **Batch Processing**: Support for large-scale device removal operations

## 🏗️ Architecture

### Script Composition

#### `Remove-ObsoleteDevices_v1.1.2.ps1`
Primary device decommissioning engine that handles:
- Device discovery across multiple systems
- Disabling in Entra ID and on-premises AD
- Removal from Intune and SCCM
- Centralized logging and error tracking

#### `Manage-SN_Tickets_v1.1.2.ps1`
Orchestration and ServiceNow integration layer that handles:
- SCTASK ticket coordination
- Ticket status updates and work notes
- Batch device processing
- Integration with Remove-ObsoleteDevices automation

## 📦 Prerequisites

### System Requirements
- Windows Server 2016 or higher / Windows 10 or higher
- PowerShell 5.0 or higher
- .NET Framework 4.7.2+

### Cloud Prerequisites
- Microsoft Entra ID tenant with service principal configured
- Microsoft Intune license
- Microsoft Graph API access

### On-Premises Prerequisites
- Active Directory (hybrid or synchronized with Entra ID)
- Configuration Manager (SCCM) site with admin privileges
- SCCM PowerShell module support

### ServiceNow Prerequisites (for Manage-SN_Tickets)
- ServiceNow tenant with REST API enabled
- OAuth2 application registered for API access
- SCTASK table access permissions

### Network Requirements
- Connectivity to Microsoft Graph endpoints (https://graph.microsoft.com)
- Connectivity to on-premises Active Directory domain controllers
- Connectivity to SCCM site servers
- Connectivity to ServiceNow instance (if using ticket management)

## 🔐 Security

### Credential Management

**This project follows security best practices:**

✅ **What's Implemented:**
- No hardcoded credentials in code
- All sensitive values passed as parameters
- Credentials stored in external secure files
- OAuth2 authentication (not basic auth)
- Proxy configuration is optional and commented out

**Required Setup:**
1. Create credential files with JSON format:
   ```json
   {
     "secret": "your_actual_secret_here"
   }
   ```

2. Secure these files with appropriate NTFS permissions:
   ```powershell
   # Restrict access to credential files
   $acl = Get-Acl ".\Credentials\entra-secret.txt"
   $acl.SetAccessRuleProtection($true, $false)
   $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
     "DOMAIN\User", "FullControl", "Allow"
   )
   $acl.AddAccessRule($rule)
   Set-Acl ".\Credentials\entra-secret.txt" $acl
   ```

3. Never commit credential files to version control

### .gitignore Configuration

```
# Credentials and secrets
*.txt
*secret*
*credential*
*password*

# Logs
*.log
*_old.log

# Device lists
Devices.txt
DeviceList.txt

# User/environment specific files
.env
local-config.ps1
```

## 📝 Configuration

### 1. Entra ID Service Principal Setup

```powershell
# Create service principal with required permissions
$app = New-AzADApplication -DisplayName "Device-Decommissioning-Automation"

# Assign required permissions:
# - Device.ReadWrite.All (Directory)
# - DeviceManagementServiceConfig.ReadWrite.All (Intune)

# Create client secret
$secret = New-AzADAppCredential -ApplicationId $app.Id
```

### 2. ServiceNow OAuth2 Application

1. In ServiceNow, navigate to: System OAuth > Application Registry
2. Create new application for "Script" type
3. Generate client credentials
4. Grant permission to read/write SCTASK and RITM tables

### 3. SCCM Permissions

Ensure service account has:
- Collection read/delete permissions
- Device delete permissions
- Query result read permissions

### 4. Create Credential Files

```powershell
# Microsoft Entra ID secret
@{ secret = "your_entra_app_secret" } | ConvertTo-Json | Out-File ".\Credentials\entra-secret.txt"

# ServiceNow secret
@{ secret = "your_servicenow_client_secret" } | ConvertTo-Json | Out-File ".\Credentials\servicenow-secret.txt"

# Restrict file permissions
Get-Item ".\Credentials\*.txt" | ForEach-Object {
    $acl = Get-Acl $_
    $acl.SetAccessRuleProtection($true, $false)
    Set-Acl $_ $acl
}
```

## 🚀 Usage

### Basic Operation - Simulation Mode (Recommended First Step)

```powershell
.\Remove-ObsoleteDevices_v1.1.2.ps1 `
  -ClientId 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' `
  -ClientSecret '.\Credentials\entra-secret.txt' `
  -TenantId 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' `
  -DeviceListPath '.\Devices.txt' `
  -LogFilePath '.\Logs\Simulation_2026-05-10.log' `
  -DefaultSite 'SITE01' `
  -FQDN 'sccm.contoso.com'
```

### Production Mode - With Destructive Operations

```powershell
.\Remove-ObsoleteDevices_v1.1.2.ps1 `
  -ClientId 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' `
  -ClientSecret '.\Credentials\entra-secret.txt' `
  -TenantId 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' `
  -DeviceListPath '.\Devices.txt' `
  -LogFilePath '.\Logs\Production_2026-05-10.log' `
  -DefaultSite 'SITE01' `
  -FQDN 'sccm.contoso.com' `
  -MaxDevices 50 `
  -Danger
```

### ServiceNow Integration

```powershell
.\Manage-SN_Tickets_v1.1.2.ps1 `
  -ClientId 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' `
  -ClientSecret '.\Credentials\entra-secret.txt' `
  -TenantId 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx' `
  -LogFilePath '.\Logs\ServiceNow_Operations_2026-05-10.log' `
  -DefaultSite 'SITE01' `
  -FQDN 'sccm.contoso.com' `
  -ServiceNowURI 'https://dev123456.service-now.com' `
  -ServiceNowClientId 'yyyyyyyy-yyyy-yyyy-yyyy-yyyyyyyyyyyy' `
  -ServiceNowClientSecret '.\Credentials\servicenow-secret.txt' `
  -MaxDevices 25 `
  -Danger
```

## 📄 Device List Format

Create a plain text file (`Devices.txt`) with one device name per line:

```
DEVICE-001
DEVICE-002
LAPTOP-USER1
DESKTOP-LAB-01
```

## 📊 Exit Codes

| Code | Status | Description |
|------|--------|-------------|
| 0 | ✅ Success | Completed successfully with no errors or warnings |
| 1 | ⚠️ Warning | Completed with warnings or non-critical errors |
| 100 | ❌ Auth Error | Authentication failed (Entra ID or ServiceNow) |
| 101 | ❌ Not Found | Device list or SCTASK record not found |
| 102 | ❌ Conn Error | SCCM connection failed |
| 110 | ❌ General Error | Unexpected error during execution |

## 📋 Logging

Logs are created in the specified `LogFilePath` with format:

```
2026-05-10 14:32:15 +00:00(UTC) | SCTASK001234 | [Done] | Device DEVICE-001 successfully disabled in Entra ID
2026-05-10 14:32:16 +00:00(UTC) | SCTASK001234 | [Warn] | Device DEVICE-002 not found in SCCM
2026-05-10 14:32:17 +00:00(UTC) | SCTASK001234 | [Fail] | Failed to remove DEVICE-003 from Intune: Permission denied
```

### Log Rotation

Logs over 50 MB are automatically rotated with `_old` suffix:
- `MainLog.log` → `MainLog_old.log` (when size exceeds 50 MB)

## 🔧 Troubleshooting

### Authentication Failures (Exit Code 100)

```powershell
# Verify Entra ID credentials
$body = @{
    grant_type    = "client_credentials"
    scope         = "https://graph.microsoft.com/.default"
    client_id     = $ClientId
    client_secret = Get-Content $ClientSecret -Raw | ConvertFrom-Json | Select-Object -ExpandProperty secret
}

Invoke-RestMethod -Uri "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token" `
  -Method POST -Body $body
```

### Device Not Found

- Verify device name exactly matches records in each system
- Check user account permissions across all systems
- Review logs for specific system where device was not found

### SCCM Connection Issues (Exit Code 102)

```powershell
# Test SCCM module
Import-Module "C:\Program Files (x86)\Microsoft Configuration Manager\AdminConsole\bin\ConfigurationManager.psd1"

# Test connectivity
Get-CMDevice -Name "DEVICE-NAME"
```

### ServiceNow API Errors

- Verify OAuth2 credentials and client secret file format
- Confirm SCTASK table permissions for service account
- Check ServiceNow instance URI is reachable
- Review ServiceNow audit logs for API requests

## 📈 Best Practices

### Pre-Deployment Validation

1. **Always test in simulation mode first**:
   ```powershell
   # Run without -Danger flag
   .\Remove-ObsoleteDevices_v1.1.2.ps1 [parameters]
   ```

2. **Validate device list**:
   - Use a small test batch (5-10 devices)
   - Verify device names match across all systems
   - Check for typos and duplicate entries

3. **Review logs carefully**:
   - Identify any warnings or errors
   - Verify expected device count
   - Validate timestamp and completion status

### Batch Processing Strategy

For large deployments (100+ devices):

```powershell
# Split into batches
$devices = Get-Content ".\Devices.txt"
$batchSize = 25
$batches = @()

for ($i = 0; $i -lt $devices.Count; $i += $batchSize) {
    $batch = $devices[$i..($i + $batchSize - 1)]
    $batch | Out-File ".\Batch_$([math]::Floor($i/$batchSize)).txt"
}

# Process each batch separately
Get-Item ".\Batch_*.txt" | ForEach-Object {
    .\Remove-ObsoleteDevices_v1.1.2.ps1 `
      -DeviceListPath $_.FullName `
      -LogFilePath ".\Logs\Batch_$($_.BaseName).log" `
      [other parameters] `
      -Danger
}
```

### Compliance & Audit Trail

- Maintain log files for regulatory compliance
- Include ticket numbers in logs for traceability
- Archive logs at regular intervals
- Use ServiceNow for centralized change tracking

