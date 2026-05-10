<#
.SYNOPSIS
Remove-ObsoleteDevices_v1.1.2.ps1 - Enterprise Device Decommissioning Automation Tool

.DESCRIPTION
This comprehensive PowerShell script automates the complete decommissioning and removal of obsolete devices
from a hybrid Microsoft environment. It orchestrates a multi-stage cleanup process across cloud and on-premises
infrastructure, ensuring devices are properly disabled, deprovisioned, and removed from all management systems.

The script performs the following operations in sequence:
1. Authenticates to Microsoft Entra ID using service principal credentials
2. Locates and processes devices from the provided device list across multiple systems
3. Disables device objects in both Microsoft Entra ID and on-premises Active Directory
4. Removes device registrations from Microsoft Intune (MDM enrollment)
5. Removes device records from Configuration Manager (SCCM)
6. Generates detailed logs of all operations for compliance and troubleshooting

The script operates in two modes:
- SIMULATION MODE (default): Performs all operations in a read-only/check mode, identifying what would be
  removed without making destructive changes. Recommended for testing and validation.
- DESTRUCTIVE MODE (-Danger flag): Executes actual removal and blocking operations against all systems.
  Reserved for production execution after validation and approval.

This tool is designed for IT administrators and infrastructure teams managing device lifecycle in
organizations utilizing Microsoft Entra ID, on-premises Active Directory, Intune, and SCCM.

PREREQUISITES:
- Registered Service Principal in Microsoft Entra ID with appropriate permissions:
  * Device.ReadWrite.All (Directory)
  * DeviceManagementServiceConfig.ReadWrite.All (Intune)
- SCCM admin account with collection and device deletion permissions
- Network connectivity to Microsoft Graph API, on-premises AD, and SCCM site
- PowerShell 5.0 or higher with Microsoft Graph modules installed
- Read access to device list file and write access to log file location

.PARAMETERS
-ClientId
    Specifies the Microsoft Entra ID Application (Client) ID of the registered service principal.
    This value is used for authentication to Microsoft Graph API.
    Type: String (GUID format)

-ClientSecret
    Specifies the file path containing the Microsoft Entra ID application client secret.
    The secret is read from a secure text file to maintain security best practices.
    Type: String (file path)

-TenantId
    Specifies the Microsoft Entra ID Tenant ID (Directory ID) for the organization.
    Type: String (GUID format)

-DeviceListPath
    Specifies the full file path to a plain text file containing the list of devices to be removed.
    Each device name should be on a separate line. The file must exist and be readable.
    Type: String (file path)

-LogFilePath
    Specifies the full file path where script execution logs will be written.
    Optional parameter; if not specified, logs will be written to the script directory.
    Type: String (file path)

-DefaultSite
    Specifies the SCCM (Configuration Manager) site code (typically 2-3 characters, e.g., 'PS1').
    Required for Intune device removal operations.
    Type: String

-FQDN
    Specifies the fully qualified domain name of the SCCM site server (e.g., 'sccm.contoso.com').
    Used to establish connection to SCCM management point.
    Type: String

-MaxDevices
    Specifies the maximum number of devices to process from the device list.
    Remaining devices beyond this limit will be ignored. Useful for staged rollouts or testing.
    Type: Integer (default: process all devices in list)

-Danger
    Specifies that the script should perform destructive operations (actual removal and blocking).
    When omitted, the script operates in simulation/check mode only.
    WARNING: Use this flag only after thorough testing and validation in simulation mode.
    Type: Switch parameter

.EXITCODES
0   : Completed successfully with no errors or warnings.
1   : Completed with warnings or non-critical errors (some devices may not have been processed).
100 : Authentication to Microsoft Entra ID failed; verify credentials and permissions.
101 : Device list file not found or is not accessible; verify file path and permissions.
102 : SCCM connection failed; verify site code, FQDN, and network connectivity.
110 : Unexpected general error during script execution; review logs for details.

.NOTES
Version:          1.1.2
Author:           Viktor Kravtsov
Creation Date:    2025-09-05
Last Modified:    2026-05-10
Purpose/Change:   Enhanced header documentation with comprehensive descriptions

Version:          1.1.0
Author:           Viktor Kravtsov
Creation Date:    2025-09-05
Purpose/Change:   Script development and bug fixes

Version:          1.0.0
Author:           Viktor Kravtsov
Creation Date:    2025-08-12
Purpose/Change:   Initial script development and release

CHANGELOG:
- v1.1.2: Improved documentation and header clarity
- v1.1.0: Added enhanced error handling and logging
- v1.0.0: Initial production release

RELATED SCRIPTS:
- Manage-SN_Tickets_v1.1.2.ps1 (ServiceNow ticket management integration)

.EXAMPLE
# SIMULATION MODE - Test run to identify devices without making changes
.\Remove-ObsoleteDevices_v1.1.2.ps1 `
  -ClientId 'xxxxxxxxx-xxxxxx-xxxxxx-xxxxxx' `
  -ClientSecret '.\ClientSecret.txt' `
  -TenantId 'xxxxx-xxxxxx-xxxxx-xxxxx-xxxxx' `
  -DeviceListPath '.\DeviceList.txt' `
  -LogFilePath '.\Logs\Remove-ObsoleteDevices_2026-05-10.log' `
  -DefaultSite 'PS1' `
  -FQDN 'sccm.contoso.com'

# PRODUCTION MODE - Execute actual device removal (use with caution)
.\Remove-ObsoleteDevices_v1.1.2.ps1 `
  -ClientId 'xxxxxxxxx-xxxxxx-xxxxxx-xxxxxx' `
  -ClientSecret '.\ClientSecret.txt' `
  -TenantId 'xxxxx-xxxxxx-xxxxx-xxxxx-xxxxx' `
  -DeviceListPath '.\DeviceList.txt' `
  -LogFilePath '.\Logs\Remove-ObsoleteDevices_2026-05-10.log' `
  -DefaultSite 'PS1' `
  -FQDN 'sccm.contoso.com' `
  -MaxDevices 15 `
  -Danger

    [Parameter(Mandatory = $false)][string] $ClientId = '',
    [Parameter(Mandatory = $false)][string] $ClientSecret = '.\File_with_secret.txt',
    [Parameter(Mandatory = $false)][string] $TenantId = '',
    [Parameter(Mandatory = $false)][string] $TicketNumber = 'SCTASKXXXXXXX',
    [Parameter(Mandatory = $false)][string] $DeviceListPath = '.\Devices.txt',
    [Parameter(Mandatory = $False)][string] $LogFilePath = '.\Remove-ObsoleteDevices.log',
    [Parameter(Mandatory = $False)][string] $DefaultSite = 'SITE01',
    [Parameter(Mandatory = $False)][string] $DefaultFQDN = 'Site.FQDN',
    [Parameter(Mandatory = $False)][string] $MaxDevices = 15,
    [Parameter(Mandatory = $False)][switch] $Danger
#>


Param (
    [Parameter(Mandatory = $false)][string] $ClientId,
    [Parameter(Mandatory = $false)][string] $ClientSecret,
    [Parameter(Mandatory = $false)][string] $TenantId,
    [Parameter(Mandatory = $false)][string] $TicketNumber,
    [Parameter(Mandatory = $false)][string] $DeviceListPath,
    [Parameter(Mandatory = $False)][string] $LogFilePath,
    [Parameter(Mandatory = $False)][string] $DefaultSite,
    [Parameter(Mandatory = $False)][string] $DefaultFQDN,
    [Parameter(Mandatory = $False)][string] $MaxDevices,
    [Parameter(Mandatory = $False)][switch] $Danger
)

################ Initialization ###########################
#set variables
$global:NotInIntune = $false
$global:NotInEntraID = $false
$global:NotInSCCM = $false
$global:NotInAD = $false
$global:N_err = 0
$global:N_wrn = 0
$global:N_Succ = 0
$global:NullDev = 0
$global:FailedDevices = @()
$global:WarnedDevices = @()
$global:SuccessDevices = @()
$global:NullDevices = @()
$global:CurrentLocation = ''
$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
$ConfigManager_modulePath = Join-Path $scriptRoot "bin\ConfigurationManager\ConfigurationManager.psd1"

# Create a result object
$global:result = [PSCustomObject]@{
    FailedDevices   = $global:FailedDevices
    WarnedDevices   = $global:WarnedDevices
    SuccessDevices  = $global:SuccessDevices
    NullDevices     = $global:NullDevices
    N_err           = $global:N_err
    N_wrn           = $global:N_wrn
    N_Succ          = $global:N_Succ
    NullDev         = $global:NullDev
    ExitCode        = 999
    ExitMsg         = If($_.Exception.Message) {$($_.Exception.Message)} else {''}
    AprCode         = '99999'
}

#Set logging files
If (-not [string]::IsNullOrWhiteSpace($LogFilePath)) {
    $DirectoryPath = Split-Path $LogFilePath -Parent
    New-Item -Path $DirectoryPath -ItemType Directory -Force| Out-Null
    $FileName = [System.IO.Path]::GetFileNameWithoutExtension($LogFilePath)
    $FileExtension = [System.IO.Path]::GetExtension($LogFilePath)
    $LogFilePath_old = Join-Path $DirectoryPath ($FileName + '_old' + $FileExtension)
    If (Test-Path -LiteralPath $LogFilePath) {
        $Size = [math]::round(((Get-Item $LogFilePath).Length) / 1MB, 5)
        If ($Size -gt 50.0) { Move-Item -Path $LogFilePath -Destination $LogFilePath_old -Force -ErrorAction Stop }
    }
}

################ Functions ################################

function Return-Result{
param(
    [string]$ExitMsg,
    [int]$ExitCode
)
    $result.FailedDevices   = $global:FailedDevices
    $result.WarnedDevices   = $global:WarnedDevices
    $result.SuccessDevices  = $global:SuccessDevices
    $result.NullDevices     = $global:NullDevices
    $result.N_err           = $global:N_err
    $result.N_wrn           = $global:N_wrn
    $result.N_Succ          = $global:N_Succ
    $result.NullDev         = $global:NullDev
    $result.ExitCode        = $ExitCode
    $result.ExitMsg         = $ExitMsg
    $result.AprCode         = $ApprovalCode
    return $result 
}

function WriteLog {
param(
    [string]$Message,
    [string]$Type = "Info"
)
    $msg = ((Get-Date -Format "yyyy-MM-dd HH:mm:ss K") + "(UTC) | [$Type] | $Message")
    if (-not [string]::IsNullOrWhiteSpace($LogFilePath)) {
        Add-Content -Path $LogFilePath -Value $msg
    }
    switch ($Type) {
        "Fail" { Write-Host $msg -ForegroundColor Red }
        "Warn" { Write-Host $msg -ForegroundColor Yellow }
        "Done" { Write-Host $msg -ForegroundColor Green }
        default { Write-Host $msg -ForegroundColor White }
    }
}

# Check required module and install if missing
function Test-Module {
param([string]$ModuleName)
    if (!(Get-Module -ListAvailable -Name $ModuleName)) {
        WriteLog "Module '$ModuleName' not found. Attempting to install for current user..." "Warn"
        try {
            Install-Module -Name $ModuleName -Scope CurrentUser -Force -ErrorAction Stop
            Import-Module -Name $ModuleName -Scope Local -Force -ErrorAction Stop
            #WriteLog "Module '$ModuleName' loaded successfully for current user." "Done"
        } 
        catch {WriteLog "Failed to install module '$ModuleName': $($_.Exception.Message)" "Fail";$global:N_err++;return Return-Result -ExitMsg "Failed to install module '$ModuleName': $($_.Exception.Message)" -ExitCode 110}
    }
    elseif (!(Get-Module -Name $ModuleName)){
        try{
            Import-Module -Name $ModuleName -Scope Local -Force -ErrorAction Stop
            #WriteLog "Module '$ModuleName' loaded successfully for current user." "Done"
        }
        catch{WriteLog "Failed to import module '$ModuleName': $($_.Exception.Message)" "Fail";$global:N_err++;return Return-Result -ExitMsg "Failed to import module '$ModuleName': $($_.Exception.Message)" -ExitCode 110}
    }
}

# Get Graph API token
function Get-GraphToken {
param(
    [string]$ClientId,
    [string]$ClientSecret,
    [string]$TenantId
)
    try {
        $Body = @{
            grant_type    = "client_credentials"
            scope         = "https://graph.microsoft.com/.default"
            client_id     = $ClientId
            client_secret = $ClientSecret
        }
        $TokenResponse = Invoke-RestMethod -Uri "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token" -Method POST -Body $Body -ErrorAction Stop
        return $TokenResponse.access_token
    } catch {
        WriteLog "Failed to get Graph API token: $($_.Exception.Message)" "Fail"
        $global:N_err++
        return Return-Result -ExitMsg "Failed to get Graph API token: $($_.Exception.Message)" -ExitCode 100
    }
}

# Get all paged Graph API items
function Get-AllGraphItems {
param(
    [string]$Uri,
    [string]$AccessToken
)
    $results = @()
    $nextLink = $Uri
    try{
        while ($nextLink) {
            $response = Invoke-RestMethod -Uri $nextLink -Headers @{Authorization = "Bearer $AccessToken"} -Method GET -ErrorAction Stop
            $results += $response.value
            $nextLink = $response.'@odata.nextLink'
        }
        If($results){return $results}
    }
    catch{}
}

# Disable device in Entra ID
function Disable-EntraDevice {
param(
    [array]$Devices,
    [string]$AccessToken
)
    try {
        $global:NotInEntraID = $false
        if ($Devices) {
            foreach ($dev in $Devices) {
                $DeviceId = $dev.id
                $DeviceName = $dev.displayName

                $check = (Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/devices/$DeviceId" -Headers @{Authorization = "Bearer $AccessToken"} -Method GET).accountEnabled
                If($check){
                ############
                    If ($Danger) {
                        Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/devices/$DeviceId" -Headers @{Authorization = "Bearer $AccessToken"; "Content-Type" = "application/json"} -Method PATCH -Body '{"accountEnabled": false}' -ErrorAction Stop >$null
                        Start-Sleep -Seconds 2
                        $check = (Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/devices/$DeviceId" -Headers @{Authorization = "Bearer $AccessToken"} -Method GET).accountEnabled
                        If($check){
                            #retry
                            Start-Sleep -Seconds 5
                            Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/devices/$DeviceId" -Headers @{Authorization = "Bearer $AccessToken"; "Content-Type" = "application/json"} -Method PATCH -Body '{"accountEnabled": false}' -ErrorAction Stop >$null
                            $check = (Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/devices/$DeviceId" -Headers @{Authorization = "Bearer $AccessToken"} -Method GET).accountEnabled
                            If($check){
                                WriteLog "$DeviceName (ID: $DeviceId) : Error disabling in Microsoft Entra ID" "Fail"
                                $global:N_err++
                                $global:FailedDevices += $DeviceName
                            }
                            else{WriteLog "$DeviceName (ID: $DeviceId) : Disabled in Microsoft Entra ID" "Done"}
                        }
                        else{WriteLog "$DeviceName (ID: $DeviceId) : Disabled in Microsoft Entra ID" "Done"}
                    }
                    else{WriteLog "$DeviceName (ID: $DeviceId) : [SIMULATION] Disabled in Microsoft Entra ID" "Done"}
                ############
                }
                else{WriteLog "$DeviceName (ID: $DeviceId) : Already disabled in Microsoft Entra ID" "Done"}
            
            }
        } 
        else {
            WriteLog "$DeviceName : Device not found in Microsoft Entra ID" "Info"
            $global:NotInEntraID = $true
            #$global:N_wrn++
            #$global:WarnedDevices += $DeviceName
        }
    } 
    catch {
        WriteLog "($DeviceName) : Error disabling in Microsoft Entra ID : $($_.Exception.Message)" "Fail"
        $global:N_err++
        $global:FailedDevices += $DeviceName
    }
}

# Delete device from Intune
function Remove-IntuneDevice {
param(
    [array]$Devices,
    [string]$AccessToken
)
    try {
        $global:NotInIntune = $false
         if ($Devices) {
            foreach ($dev in $Devices) {
                $DeviceName = $dev.deviceName
                $IntuneId = $dev.id
                If (-not [string]::IsNullOrWhiteSpace($IntuneId)) { #(($IntuneId -ne '') -or($null -ne $IntuneId))
                    If ($Danger) {
                    ##################
                        Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/$IntuneId" -Headers @{Authorization = "Bearer $AccessToken"} -Method DELETE -ErrorAction Stop
                        try {
                            $check = Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/$IntuneId" -Headers @{Authorization = "Bearer $AccessToken"} -Method GET
                            #retry
                            Start-Sleep -Seconds 5
                            Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/$IntuneId" -Headers @{Authorization = "Bearer $AccessToken"} -Method DELETE -ErrorAction Stop
                            try {
                                $check = Invoke-RestMethod -Uri "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices/$IntuneId" -Headers @{Authorization = "Bearer $AccessToken"} -Method GET
                                WriteLog "$DeviceName (ID: $DeviceId) : Error deleting from Intune" "Fail"
                            }
                            catch {WriteLog "$DeviceName (ID: $IntuneId) : Deleted from Intune" "Done"}
                        }
                        catch {WriteLog "$DeviceName (ID: $IntuneId) : Deleted from Intune" "Done"}
                    ###############
                    }
                    else{WriteLog "$DeviceName (ID: $IntuneId) : [SIMULATION] Deleted from Intune" "Done"}
                }
            } 
        }
        else {
            WriteLog "$DeviceName : Device not found in Intune" "Info"
            $global:NotInIntune = $true
            #$global:N_wrn++
            #$global:WarnedDevices += $DeviceName
        }
    } 
    catch {
        WriteLog "($DeviceName) : Error deleting from Intune : $($_.Exception.Message)" "Fail"
        $global:N_err++
        $global:FailedDevices += $DeviceName
    }
}

# Disable device in on-prem AD
function Disable-ADDevice {
param([string]$DeviceName)
     try {
        $global:NotInAD = $false
        try{$ADDevice = Get-ADComputer -Identity $DeviceName -ErrorAction SilentlyContinue}catch{}
        if ($ADDevice) {
            $ADDeviceStatus = Get-ADComputer -Identity $ADDevice.DistinguishedName -Properties Enabled
            if ($ADDeviceStatus.Enabled) {
                # Get current description
                $CurrentDescription = (Get-ADComputer -Identity $ADDevice.DistinguishedName -Properties Description).Description
                
                # Prepare new description
                If ([string]::IsNullOrEmpty($CurrentDescription)){$NewDescription = "Disabled by automated request $($TicketNumber)"}
                else{
                    $NewDescription = "$CurrentDescription | Disabled by automated request $($TicketNumber)"
                }
                ###################
                If ($Danger) {
                    # Disable the AD device account
                    Disable-ADAccount -Identity $ADDevice.DistinguishedName -ErrorAction Stop
                    # Check if the account is disabled
                    $ADDeviceStatus = Get-ADComputer -Identity $ADDevice.DistinguishedName -Properties Enabled
                    if ($ADDeviceStatus.Enabled) {
                        Start-Sleep -Seconds 5
                        # Retry 
                        Disable-ADAccount -Identity $ADDevice.DistinguishedName -ErrorAction Stop
                        $ADDeviceStatus = Get-ADComputer -Identity $ADDevice.DistinguishedName -Properties Enabled

                        if ($ADDeviceStatus.Enabled) {
                            WriteLog "$DeviceName (GUID: $($ADDevice.ObjectGUID)) : Disabling in AD failed" "Fail"
                            $global:N_err++
                            $global:FailedDevices += $DeviceName
                        } 
                        else {
                            # Update the description  
                            Set-ADComputer -Identity $ADDevice.DistinguishedName -Description ($NewDescription + "$(Get-Date -Format 'yyyy-MM-dd HH:mm')") 
                            WriteLog "$DeviceName (GUID: $($ADDevice.ObjectGUID)) : Disabled in AD" "Done"
						}                    
                    } 
                    else {
                        # Update the description            20.08.2025 02:35:03
                        Set-ADComputer -Identity $ADDevice.DistinguishedName -Description ($NewDescription + "$(Get-Date -Format 'dd.MM.yyyy HH:mm:ss')")
                        WriteLog "$DeviceName (GUID: $($ADDevice.ObjectGUID)) : Disabled in AD" "Done"
                    }
                    ###################
                }
                else{WriteLog "$DeviceName (GUID: $($ADDevice.ObjectGUID)) : [SIMULATION] Disabled in AD" "Done"}

            }
            else{WriteLog "$DeviceName (GUID: $($ADDevice.ObjectGUID)) : Already disabled in AD" "Done"} 
        } 
        else {
            WriteLog "$DeviceName : Device not found in AD" "Info"
            $global:NotInAD = $true
            #$global:N_wrn++
            #$global:WarnedDevices += $DeviceName
        }
    } 
    catch {
        WriteLog "($DeviceName) : Error disabling in AD : $($_.Exception.Message)" "Fail"
        $global:N_err++
        $global:FailedDevices += $DeviceName
        return $false
    }
}

function Remove-SCCMDevice {
param(
    [string]$DeviceName
)
    try {
        $global:NotInSCCM = $false
        $CMPSSuppressFastNotUsedCheck = $true
        Set-Location "$SiteCode`:" -ErrorAction Stop
        $SCCMDevice = Get-CMDevice -Name $DeviceName -ErrorAction SilentlyContinue
        if ($SCCMDevice) {
            If ($Danger) {
                # Remove the SCCM device
                Remove-CMDevice -DeviceId $SCCMDevice.ResourceID -Force -ErrorAction Stop
                #try {
                $SCCMDeviceCheck = Get-CMDevice -ResourceId $SCCMDevice.ResourceID
                If (-not [string]::IsNullOrWhiteSpace($SCCMDeviceCheck)) {
                    #retry
                    Start-Sleep -Seconds 5
                    Remove-CMDevice -DeviceId $SCCMDevice.ResourceID -Force -ErrorAction Stop
                    #try {
                    $SCCMDeviceCheck = Get-CMDevice -ResourceId $SCCMDevice.ResourceID
                    If (-not [string]::IsNullOrWhiteSpace($SCCMDeviceCheck)) {
                        WriteLog "$DeviceName (ResourceID: $($SCCMDevice.ResourceID)) : Remove from SCCM failed" "Fail"
                        $global:N_wrn++
                        $global:WarnedDevices += $DeviceName
                        }
                    else{WriteLog "$DeviceName (ResourceID: $($SCCMDevice.ResourceID)) : Removed from SCCM" "Done"} 
 
                    #}
                    #catch{WriteLog "$DeviceName (ResourceID: $($SCCMDevice.ResourceID)) : Removed from SCCM" "Done"}
                }
                else{WriteLog "$DeviceName (ResourceID: $($SCCMDevice.ResourceID)) : Removed from SCCM" "Done"}


                #}
                #catch{WriteLog "$DeviceName (ResourceID: $($SCCMDevice.ResourceID)) : Error removing from SCCM" "Done"}
            }
            else{WriteLog "$DeviceName (ResourceID: $($SCCMDevice.ResourceID)) : [SIMULATION] Removed from SCCM" "Done"}
        } 
        else {
            WriteLog "$DeviceName : Device not found in SCCM" "Info"
            $global:NotInSCCM = $true
            #$global:N_wrn++
            #$global:WarnedDevices += $DeviceName
        }
    } 
    catch {
        WriteLog "($DeviceName) : Error removing from SCCM : $($_.Exception.Message)" "Fail"
        $global:N_err++
        $global:FailedDevices += $DeviceName
    }
    finally {Set-Location $CurrentLocation}
}

function Get-DevList {
param(
    [string]$Path
)

    if (!(Test-Path $Path)) {
        WriteLog "Device list file not found: $Path" "Fail"
        return Return-Result -ExitMsg "Device list file not found: $Path" -ExitCode 101
    }

    # Determine file extension
    $extension = [System.IO.Path]::GetExtension($Path)

    # Load devices based on file type
    if ($extension -eq ".csv") {
        $Devices = Import-Csv -Path $Path
        # Expecting a column named 'DeviceName'
        $CleanDevices = $Devices | Where-Object { $_.DeviceName -and $_.DeviceName.Trim() -ne "" } | ForEach-Object {
            $_.DeviceName = $_.DeviceName.Trim() -replace ' ', ''
            $_
        }
    }
    elseif ($extension -eq ".txt") {
        $Devices = Get-Content -Path $Path | Where-Object { $_.Trim() -ne "" }
        # Convert each line into a custom object with DeviceName property
        $CleanDevices = $Devices | ForEach-Object {
            [PSCustomObject]@{ DeviceName = $_.Trim() -replace ' ', '' }
        }
    }
    else {
        WriteLog "Unsupported file type: $extension. Please use .csv or .txt." "Fail"
        return Return-Result -ExitMsg "Unsupported file type: $extension. Please use .csv or .txt." -ExitCode 101
    }

    # Remove empty entries and duplicates
    $CleanDevices = $CleanDevices | Where-Object { $_.DeviceName -ne "" }
    $uniqueDevices = $CleanDevices | Sort-Object DeviceName -Unique 
    #| Select-Object -First $MaxDevices
    if($uniqueDevices.Count -gt $MaxDevices) {
        $uniqueDevices = $uniqueDevices| Select-Object -First $MaxDevices
        WriteLog "Device list is over the limit of $($MaxDevices). Exceeding devices will be ignored." "Warn"
    }
    $duplicates = $CleanDevices | Group-Object DeviceName | Where-Object { $_.Count -gt 1 } | Select-Object -ExpandProperty Name

    if ($duplicates) {
        WriteLog "Duplicate device names found and removed: $($duplicates -join ', ')" "Warn"
    }

    return $uniqueDevices
}

############# MAIN EXECUTION ##################################
#Clear-Host
WriteLog "***********************************************************************" "Done"
WriteLog "STARTEDBY         : $env:USERNAME" "Done"
WriteLog "Task Number       : $TicketNumber" "Done"
WriteLog "Devices List Path : $DeviceListPath" "Done"
WriteLog "Logs File Path    : $LogFilePath" "Done"
WriteLog "Default SCCM Site : $DefaultSite [$DefaultFQDN]" "Done"
WriteLog "Device list max   : $MaxDevices" "Done"
WriteLog "DestructiveMode   : $Danger" "Done"
WriteLog "***********************************************************************" "Done"

$CurrentLocation = Get-Location
try {
    # Ensure ConfigurationManager&ActiveDirectory modules are available
    # Check required module and install if missing    
    try{
        Import-Module $ConfigManager_modulePath
        #WriteLog "Module 'ConfigurationManager' loaded successfully from local copy." "Done"
    }
    catch{WriteLog "Failed to import local copy of module 'ConfigurationManager': $($_.Exception.Message)" "Fail";$global:N_err++;return Return-Result -ExitMsg "Failed to import local copy of module 'ConfigurationManager': $($_.Exception.Message)" -ExitCode 110}


    $Test2 = Test-Module -ModuleName ActiveDirectory;If (-not [string]::IsNullOrWhiteSpace($Test2.ExitCode)) {return $Test2}


    #set MS Graph connection authentification
    if (Test-Path -LiteralPath $ClientSecret){
        try {
            $ClientSecret = get-content $ClientSecret -erroraction stop
            if ($null -eq $ClientSecret) {
                WriteLog "Please supply Azure Application credentials with proper permissions via txt files: ClientSecret.txt" "Fail"
                $global:N_err++
                return Return-Result -ExitMsg "Please supply Azure Application credentials with proper permissions via txt files: ClientSecret.txt" -ExitCode 100
            }
        } catch {
            WriteLog "Unable to obtain credentials/tenant info: $($_.Exception.Message)" "Fail"
            $global:N_err++
            return Return-Result -ExitMsg "Unable to obtain credentials/tenant info: $($_.Exception.Message)" -ExitCode 100
        }
    }

    #Get tocken for Connect to EntraID&Intune
    $AccessToken = Get-GraphToken -ClientId $ClientId -ClientSecret $ClientSecret -TenantId $TenantId;If (-not [string]::IsNullOrWhiteSpace($AccessToken.ExitCode)) {return $AccessToken}
    
    #Connect to SCCM
    $siteCode = (Get-PSDrive -PSProvider CMSite -ErrorAction SilentlyContinue | Select-Object -First 1).Name
    if (!($siteCode)) {
        try{
            New-PSDrive -Name $DefaultSite -PSProvider CMSite -Root $DefaultFQDN -ErrorAction Stop >$null
            $siteCode = $DefaultSite
            #Set-Location "$SiteCode`:" -ErrorAction Stop
        }
        catch{
            WriteLog "Failed to create connection to SCCM site $($DefaultFQDN)." "Fail"
            $global:N_err++
        }
        
    }
    
    #get devicelist from TXT file
    $DevicesRaw = Get-DevList -Path $DeviceListPath;If (-not [string]::IsNullOrWhiteSpace($Devices.ExitCode)) {return $Devices}

    $Devices = $DevicesRaw | Where-Object {($_.DeviceName -notlike "*iphone*") -and ($_.DeviceName -notlike "*ipad*")}
    $Forbidden_devices = $DevicesRaw | Where-Object {($_.DeviceName -like "*iphone*") -or ($_.DeviceName -like "*ipad*")}
    If ($Forbidden_devices){
        foreach($forb_device in $Forbidden_devices){
            $global:N_wrn++
            $global:WarnedDevices += ($forb_device.DeviceName.ToString())
        }
    }

    foreach ($Device in $Devices) {
        $DeviceName = $Device.DeviceName
        WriteLog "$DeviceName processing ..." "Info"

        #Get EntraDevice
        $filter = "displayName eq '$DeviceName'"
        $uri = "https://graph.microsoft.com/v1.0/devices?`$filter=$filter"
        $EntraDevice = Get-AllGraphItems -Uri $uri -AccessToken $AccessToken

        #Get IntuneDevice
        $filter = "deviceName eq '$DeviceName'"
        $uri = "https://graph.microsoft.com/v1.0/deviceManagement/managedDevices?`$filter=$filter"
        $IntuneDevice = Get-AllGraphItems -Uri $uri -AccessToken $AccessToken

        # Disable in EntraID
        Disable-EntraDevice -Devices $EntraDevice -AccessToken $AccessToken
        # Delete from Intune
        Remove-IntuneDevice -Devices $IntuneDevice -AccessToken $AccessToken
        # Delete from SCCM
        If ($SiteCode) {Remove-SCCMDevice -DeviceName $DeviceName}
        else {WriteLog "$DeviceName : Processing in SCCM skipped - no connection to SCCM" "Info"}
        # Disable in AD
        Disable-ADDevice -DeviceName $DeviceName

        If ($NotInIntune -and($NotInEntraID) -and($NotInSCCM) -and($NotInAD)) {
            $global:NullDevices += $DeviceName
            $global:NullDev++
            #$global:N_wrn++
            #$global:WarnedDevices += $DeviceName
        }
        else{
            $global:N_Succ++
            $global:SuccessDevices += $DeviceName
        }

    }

    # Summary reporting
    if ($global:FailedDevices.Count -gt 0) {
        WriteLog ("Failed device(s): " + ($global:FailedDevices | Sort-Object -Unique | Out-String)) "Fail"
    }
    if ($global:WarnedDevices.Count -gt 0) {
        WriteLog ("Device(s) with warnings:`n" + ($global:WarnedDevices | Sort-Object -Unique | Out-String)) "Warn"
    }
    if ($global:SuccessDevices.Count -gt 0) {
        WriteLog ("Device(s) processed successfully:`n" + ($global:SuccessDevices | Sort-Object -Unique | Out-String)) "Done"
    }
    if ($global:NullDevices.Count -gt 0) {
        WriteLog ("Device(s) do not exist in EntraID, AD, Intune, or SCCM:`n" + ($global:NullDevices | Sort-Object -Unique | Out-String)) "Done"
    }

    if (($N_err -eq 0) -and ($N_wrn -eq 0)) {
        WriteLog "Device clean-up completed successfully with $global:N_err errors $global:N_wrn warnings." "Done"
        #Generate approval code
        $ApprovalCode = "{0:D4}" -f (Get-Random -Minimum 0 -Maximum 10000)
        WriteLog "***********************************************************************" "Done"
        WriteLog "ApprovalCode: $ApprovalCode" "Done"
        return Return-Result -ExitMsg "Device clean-up completed successfully with $global:N_err errors $global:N_wrn warnings." -ExitCode 0 
    } else {
        WriteLog "Device clean-up completed with $global:N_err errors $global:N_wrn warnings." "Warn"
        #pause
        return Return-Result -ExitMsg "Device clean-up completed with $global:N_err errors $global:N_wrn warnings." -ExitCode 1 
    }

} 
catch {
    WriteLog "General error, Remove-ObsoleteDevices script terminated: $($_.Exception.Message)" "Fail"
    #pause
    return Return-Result -ExitMsg "General error, Remove-ObsoleteDevices script terminated: $($_.Exception.Message)" -ExitCode 110
}