<#
.SYNOPSIS
Manage-SN_Tickets_v1.1.2.ps1 - ServiceNow SCTASK Integration and Orchestration Engine

.DESCRIPTION
This PowerShell script serves as the orchestration and management layer for the Remove-ObsoleteDevices
automation framework. It provides comprehensive ServiceNow (Snow) SCTASK ticket integration, status tracking,
and reporting capabilities throughout the device decommissioning lifecycle.

The script manages the following operational aspects:

TICKET COORDINATION:
1. Manages SCTASK tickets in ServiceNow during device removal operations
2. Logs device processing status and results to ticket work notes
3. Provides real-time feedback to IT service management platform

INTEGRATION LAYER:
1. Serves as the primary interface between Remove-ObsoleteDevices automation and ServiceNow
2. Orchestrates multi-stage device removal operations across SCTASK tickets
3. Coordinates authentication and credential management for multiple systems
4. Manages centralized logging for enterprise-wide device lifecycle tracking

STATUS MANAGEMENT:
1. Updates ticket states based on device removal progress (pending, in-progress, completed)
2. Escalates issues and failures to IT administrators via ticket comments
3. Maintains audit trail of all operations for compliance and troubleshooting
4. Generates summary reports for stakeholder communication

This tool is designed for IT infrastructure teams, and automation coordinators
managing enterprise device lifecycle through ServiceNow and hybrid Microsoft environments.

PREREQUISITES:
- ServiceNow tenant with REST API access enabled
- SCTASK table accessible and properly configured
- Integration user account with permission to create/update SCTASK records
- Network connectivity to ServiceNow instance
- Valid Microsoft authentication credentials (Entra ID service principal)
- SCCM admin privileges for device management operations
- PowerShell 5.0 or higher

SYSTEM DEPENDENCIES:
- Remove-ObsoleteDevices_v1.1.2.ps1 (device decommissioning script)
- ServiceNow API connector libraries
- Microsoft Graph API access
- Configuration Manager (SCCM) PowerShell module

.PARAMETERS
-ClientId
    Specifies the Microsoft Entra ID Application (Client) ID of the registered service principal.
    This principal must have 'Intune PowerShell for UEM' permissions assigned.
    Used for authentication to Microsoft Graph API for device operations.
    Type: String (GUID format)
    Example: 'a1b2c3d4-e5f6-7a8b-9c0d-e1f2a3b4c5d6'

-ClientSecret
    Specifies the file path containing the Microsoft Entra ID application client secret.
    The secret is read from a secure text file to maintain security best practices.
    This credential is used with the ClientId for service principal authentication.
    Type: String (file path)
    Example: '.\Credentials\entra-secret.txt'

-TenantId
    Specifies the Microsoft Entra ID Tenant ID (Directory ID) for the organization.
    Used to authenticate and establish connection to Microsoft Graph API endpoints.
    Type: String (GUID format)
    Example: 'x1y2z3a4-b5c6-7d8e-9f0a-b1c2d3e4f5a6'

-LogFilePath
    Specifies the full file path where script execution logs will be written.
    This centralized log is used for comprehensive audit trails and troubleshooting.
    Logs include ticket IDs, device names, operation status, and timestamps.
    Type: String (file path)
    Example: '.\Logs\MainLog_ServiceNow_Operations.log'

-DefaultSite
    Specifies the SCCM (Configuration Manager) site code (typically 2-3 characters, e.g., 'PS1').
    Required for coordinating device removal operations with SCCM infrastructure.
    Type: String
    Example: 'SITE01'

-FQDN
    Specifies the fully qualified domain name of the SCCM site server (e.g., 'sccm.contoso.com').
    Used to establish connection to SCCM management point for device operations.
    Type: String
    Example: 'sccm.contoso.com'

-MaxDevices
    Specifies the maximum number of devices to process from the SCTASK operation.
    Remaining devices beyond this limit will be skipped.
    Type: Integer
    Example: 15

-Danger
    Specifies that the script should perform destructive operations (actual removal and blocking).
    When omitted, the script operates in simulation/check mode only, validating without changes.
    WARNING: Use this flag only after thorough testing and validation in simulation mode.
    Type: Switch parameter

-ServiceNowURI
    Specifies the base URI of the ServiceNow instance (e.g., 'https://dev123456.service-now.com').
    Used to construct API endpoints for SCTASK ticket operations.
    Type: String (URI format)
    Example: 'https://dev123456.service-now.com'

-ServiceNowClientId
    Specifies the ServiceNow OAuth2 Application Client ID for API authentication.
    Used with ServiceNowClientSecret for REST API access to ServiceNow.
    Type: String (GUID or client ID format)

-ServiceNowClientSecret
    Specifies the file path containing the ServiceNow OAuth2 Application client secret.
    The secret is read from a secure text file to maintain security best practices.
    Type: String (file path)
    Example: '.\Credentials\servicenow-secret.txt'

.EXITCODES
0   : Completed successfully with no errors or warnings.
1   : Completed with warnings or non-critical errors (some devices may not have been processed).
100 : Authentication to Microsoft Entra ID or ServiceNow failed; verify credentials and permissions.
101 : SCTASK record not found or not accessible; verify ticket ID and access permissions.
102 : SCCM connection failed; verify site code, FQDN, and network connectivity.
110 : Unexpected general error during script execution; review logs for details.

.NOTES
Version:          1.1.2
Author:           Viktor Kravtsov
Creation Date:    2025-12-05
Last Modified:    2026-05-10
Purpose/Change:   Enhanced header documentation with comprehensive ServiceNow integration details

Version:          1.1.0
Author:           Viktor Kravtsov
Creation Date:    2025-12-05
Purpose/Change:   Added improved error handling and ServiceNow API integration

Version:          1.0.0
Author:           Viktor Kravtsov
Creation Date:    2025-12-05
Purpose/Change:   Initial script development and release

CHANGELOG:
- v1.1.2: Improved documentation and header clarity
- v1.1.0: Enhanced error handling and logging
- v1.0.0: Initial production release

RELATED SCRIPTS:
- Remove-ObsoleteDevices_v1.1.2.ps1 (Device decommissioning and removal automation)

.EXAMPLE
# SIMULATION MODE - Test run to validate SCTASK and device operations without making changes
.\Manage-SN_Tickets_v1.1.2.ps1 `
  -ClientId 'a1b2c3d4-e5f6-7a8b-9c0d-e1f2a3b4c5d6' `
  -ClientSecret '.\Credentials\entra-secret.txt' `
  -TenantId 'x1y2z3a4-b5c6-7d8e-9f0a-b1c2d3e4f5a6' `
  -LogFilePath '.\Logs\MainLog_ServiceNow_2026-05-10.log' `
  -DefaultSite 'SITE01' `
  -FQDN 'sccm.contoso.com'

# PRODUCTION MODE - Execute actual SCTASK updates and device removal operations (use with caution)
.\Manage-SN_Tickets_v1.1.2.ps1 `
  -ClientId 'a1b2c3d4-e5f6-7a8b-9c0d-e1f2a3b4c5d6' `
  -ClientSecret '.\Credentials\entra-secret.txt' `
  -TenantId 'x1y2z3a4-b5c6-7d8e-9f0a-b1c2d3e4f5a6' `
  -LogFilePath '.\Logs\MainLog_ServiceNow_2026-05-10.log' `
  -DefaultSite 'SITE01' `
  -FQDN 'sccm.contoso.com' `
  -ServiceNowURI 'https://dev123456.service-now.com' `
  -ServiceNowClientId 'b5c6d7e8-f9a0-1b2c-3d4e-5f6a7b8c9d0e' `
  -ServiceNowClientSecret '.\Credentials\servicenow-secret.txt' `
  -MaxDevices 15 `
  -Danger
#>

Param (
    [Parameter(Mandatory = $true)][string] $ClientId,
    [Parameter(Mandatory = $true)][string] $ClientSecret,
    [Parameter(Mandatory = $true)][string] $TenantId,
    [Parameter(Mandatory = $true)][string] $LogFilePath = '.\Logs\MainLog_Remove-ObsoleteDevices.log',
    [Parameter(Mandatory = $true)][string] $DefaultSite,
    [Parameter(Mandatory = $true)][string] $DefaultFQDN,
    [Parameter(Mandatory = $true)][string] $MaxDevices,
    [Parameter(Mandatory = $true)][string] $ServiceNowURI,
    [Parameter(Mandatory = $true)][string] $ServiceNowClientId,
    [Parameter(Mandatory = $true)][string] $ServiceNowClientSecret,
    [Parameter(Mandatory = $False)][switch] $Danger
)

################ functions area ###########################
function WriteLog {
    param(
        [string]$Message,
        [string]$Type = "Info"
    )
    $Message = $Message -replace "`r?`n", ' '
    $msg = ((Get-Date -Format "yyyy-MM-dd HH:mm:ss K") + "(UTC) | $tasknumber | [$Type] | $Message")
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

function Update-SN_SCTASK {
    param(
        [Parameter(Mandatory = $true)]
        [string] $SCTASKID,                 # sc_task.sys_id
        [string] $comments,              # optional: visible to requester (additional_comments)
        [string] $Worknote,              # optional: internal work notes
        [string] $assigned_to,           # optional: user sys_id
        [Nullable[int]] $state           # optional: (1)OPEN. (2)work in progress, (3)Close, (-5)on hold
    )

    # Build payload only from provided params
    $payload = @{}
    if ($PSBoundParameters.ContainsKey('comments') -and [string]::IsNullOrWhiteSpace($comments) -eq $false) { $payload.comments = $comments }
    if ($PSBoundParameters.ContainsKey('WorkNote') -and [string]::IsNullOrWhiteSpace($WorkNote) -eq $false) { $payload.work_notes = $WorkNote }
    if ($PSBoundParameters.ContainsKey('assigned_to') -and [string]::IsNullOrWhiteSpace($assigned_to) -eq $false) { $payload.assigned_to = $assigned_to }
    if ($PSBoundParameters.ContainsKey('state') -and $null -ne $state) { $payload.state = [int]$state }
    if ($payload.Count -eq 0) { throw "No update fields provided. Supply at least one of: -comments, -WorkNote, -assigned_to, -state." }

    $body = $payload | ConvertTo-Json

    # Use sc_task endpoint for catalog tasks
    $uri = "$Service_Now_URI/table/sc_task/$SCTASKID"

    # PATCH is safer for partial updates than PUT
    $resp = Invoke-WebRequest -UseBasicParsing -Headers $headers -Method PATCH -Uri $uri -Body $body -ContentType 'application/json'
    return ($resp.Content | ConvertFrom-Json).result
}

function Update-SN_RITM {
    param(
        [Parameter(Mandatory = $true)]
        [string] $RITMID,                # sc_req_item.sys_id
        [string] $comments,              # optional: visible to requester (Additional comments)
        [string] $Worknote,              # optional: internal work notes
        [string] $assigned_to,           # optional: user sys_id
        [Nullable[int]] $state           # optional: (1)Open, (2)Work in Progress, (3)Closed, (-5)On Hold
    )


    $payload = @{}
    if ($PSBoundParameters.ContainsKey('comments') -and [string]::IsNullOrWhiteSpace($comments) -eq $false) { $payload.comments = $comments }
    if ($PSBoundParameters.ContainsKey('Worknote') -and [string]::IsNullOrWhiteSpace($Worknote) -eq $false) { $payload.work_notes = $Worknote }
    if ($PSBoundParameters.ContainsKey('assigned_to') -and [string]::IsNullOrWhiteSpace($assigned_to) -eq $false) { $payload.assigned_to = $assigned_to }
    if ($PSBoundParameters.ContainsKey('state') -and $null -ne $state) { $payload.state = [int]$state }
    if ($payload.Count -eq 0) { throw "No update fields provided. Supply at least one of: -comments, -Worknote, -assigned_to, -state." }

    $body = $payload | ConvertTo-Json

    # Use sc_req_item endpoint for RITM updates
    $uri = "$Service_Now_URI/table/sc_req_item/$RITMID"

    # PATCH is safer for partial updates than PUT
    $resp = Invoke-WebRequest -UseBasicParsing -Headers $headers -Method PATCH -Uri $uri -Body $body -ContentType 'application/json'
    return ($resp.Content | ConvertFrom-Json).result
}

function Add-SNAttachment {
    [CmdletBinding()]
    param(
        [Parameter(ParameterSetName = 'SCTASK', Mandatory = $true)]
        [string] $SCTASKID,          # sc_task.sys_id
        [Parameter(ParameterSetName = 'RITM', Mandatory = $true)]
        [string] $RITMID,       # sc_req_item.sys_id
        [Parameter(Mandatory = $true)]
        [string] $File             # local file path
    )

    # Validate file path
    if (-not (Test-Path -LiteralPath $File)) { throw "File not found: $File" }

    # Ensure headers include Accept: application/json
    if (-not $Headers.ContainsKey("Accept")) { $Headers["Accept"] = "application/json" }

    # URL-encode file name
    $fileNameRaw = [System.IO.Path]::GetFileName($File)
    $fileNameEnc = [System.Uri]::EscapeDataString($fileNameRaw)

    # Determine target table + sys_id based on the active parameter set
    switch ($PSCmdlet.ParameterSetName) {
        'SCTASK' { $tableName = 'sc_task'; $recordSysId = $SCTASKID }
        'RITM' { $tableName = 'sc_req_item'; $recordSysId = $RITMID }
        default { throw "Unsupported parameter set. Provide either -SCTASK_ID (SCTASK) or -RITM_ID (RITM)." }
    }

    # Build upload URI
    $uploadUri = "$Service_Now_URI/attachment/file?table_name=$tableName&table_sys_id=$recordSysId&file_name=$fileNameEnc"

    # Post the file (streamed)
    try {
        $response = Invoke-RestMethod -Uri $uploadUri `
            -Method POST `
            -Headers $Headers `
            -InFile $File `
            -ContentType "application/octet-stream" `
            -ErrorAction Stop
        return $response
    }
    catch {
        throw "Attachment failed for table '$tableName', sys_id '$recordSysId': $($_.Exception.Message)"
    }
}

function Get-SN_SCTASK {
    param(
        [Parameter(Mandatory = $true)]
        [string]$AssignmentGroup,     # assignment group name OR sys_id
        [Parameter(Mandatory = $true)]
        [string]$CategoryItem,        # catalog item name OR sys_id (used via request_item.cat_item)
        [Parameter(Mandatory = $true)]
        [string]$ShortDescription,
        [string]$assigned_to,
        [int]$State,
        [int]$Limit = 1000           # max records to return (pagination not implemented here)
    )
    try {
        $queryParts = @()

        # assignment_group: sys_id
        $queryParts += "assignment_group=$AssignmentGroup"
        # request_item.cat_item: sys_id
        $queryParts += "request_item.cat_item=$CategoryItem"
        # Exact short_description match
        $queryParts += "short_description=$ShortDescription"
        #assigned_to optional
        if ($PSBoundParameters.ContainsKey('assigned_to') -and [string]::IsNullOrWhiteSpace($assigned_to) -eq $false) {
            $queryParts += "assigned_to=$assigned_to"
        }
        # state optional
        if ($PSBoundParameters.ContainsKey('State') -and $null -ne $State) {
            $queryParts += "state=$State"
        }
        
        $queryParts += "active=true"

        # Join the query with '^' and URL-encode safely
        $rawQuery = [string]::Join('^', $queryParts)
        $encodedQuery = [System.Uri]::EscapeDataString($rawQuery)

        $fields = "number,sys_id,short_description,assignment_group,assigned_to,request_item,state,sys_class_name"

        # Build URI with display values for friendlier output
        $uri = "$Service_Now_URI/table/sc_task?sysparm_query=$encodedQuery&sysparm_limit=$Limit&sysparm_display_value=all&sysparm_fields=$fields&sysparm_exclude_reference_link=true"
        #$uri = "$Service_Now_URI/table/task?sysparm_query=$encodedQuery&sysparm_limit=$Limit&sysparm_display_value=true"

        $resp = Invoke-WebRequest -UseBasicParsing -Headers $headers -Method GET -Uri $uri
        $data = $resp.Content | ConvertFrom-Json

        # Handle both plain array/object or { result = [...] } shapes
        $ticketsRaw = if ($null -ne $data.result) { $data.result } else { $data }
        if ($null -eq $ticketsRaw) { return @() }
        # Return as array       
        else { return @($ticketsRaw) }
    }
    catch {
        throw "Get-SN_SCTASK function failed: $($_.Exception.Message)"
    }
}

################ Initialization ###########################
try {
    #set variables
    $scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Definition
    $timestamp = get-date -Format "yyyy-MM-dd__HH-mm"
    $assigned_group = "aqzqswxedcrvtgb55byy777b5t4"      # Infrastrture croup ID
    $category_item = "m3m3j3j4k45j5j67h7g8f8f8g6h5"  # SN template ID
    $short_desc = 'removal Devices' # SN template short description
    $tasknumber = ''
    $ID_service_mulesoft = "1a2d3f4g5h6j78" #    Service  account ID



    #Set logging files
    If (-not [string]::IsNullOrWhiteSpace($LogFilePath)) {
        $DirectoryPath = Split-Path $LogFilePath -Parent
        New-Item -Path $DirectoryPath -ItemType Directory -Force | Out-Null
        $FileName = [System.IO.Path]::GetFileNameWithoutExtension($LogFilePath)
        $FileExtension = [System.IO.Path]::GetExtension($LogFilePath)
        $LogFilePath_old = Join-Path $DirectoryPath ($FileName + '_old' + $FileExtension)
        If (Test-Path -LiteralPath $LogFilePath) {
            $Size = [math]::round(((Get-Item $LogFilePath).Length) / 1MB, 5)
            If ($Size -gt 50.0) { Move-Item -Path $LogFilePath -Destination $LogFilePath_old -Force -ErrorAction Stop }
        }
    }

    #Set proxy connection (optional - uncomment and customize if proxy is required)
    # [system.net.webrequest]::defaultwebproxy = new-object system.net.webproxy('http://proxy.contoso.com:8888')
    # [system.net.webrequest]::defaultwebproxy.credentials = [System.Net.CredentialCache]::DefaultNetworkCredentials
    # [system.net.webrequest]::defaultwebproxy.BypassProxyOnLocal = $true

    #Set SN connection header from parameters
    $Service_Now_URI = $ServiceNowURI
    $SNClient_Id = $ServiceNowClientId
    
    # Read ServiceNow client secret from file
    if (-not (Test-Path -LiteralPath $ServiceNowClientSecret)) {
        throw "ServiceNow client secret file not found: $ServiceNowClientSecret"
    }
    $SNClient_Secret = Get-Content -LiteralPath $ServiceNowClientSecret -Raw -ErrorAction Stop | ConvertFrom-Json | Select-Object -ExpandProperty secret

    $Headers = @{
        'client_id'     = $SNClient_Id 
        'client_secret' = $SNClient_Secret 
        'Accept'        = 'application/json'
        'Content-Type'  = 'application/json'
    }
}
catch {
    WriteLog "Initialisation general error, Manage-SN_Tickets script terminated: $($_.Exception.Message)" "Fail"
    Exit 1
}


################## main area  #############################

try {
    Clear-Host
    WriteLog "***********************************************************************" "Done"
    WriteLog "STARTEDBY         : $env:USERNAME" "Done"
    #WriteLog "Logs File Path    : $LogFilePath" "Done"
    #WriteLog "Device list max   : $MaxDevices" "Done"
    #WriteLog "DestructiveMode   : $Danger" "Done"
    #WriteLog "***********************************************************************" "Done"

    #Get list of tickets from ServiceNow
    try {
        #$Active_tasks = Get-SN_SCTASK -AssignmentGroup $assigned_group -CategoryItem $category_item -ShortDescription $short_desc -assigned_to $ID_VKRavtsov -State 2
        $Active_tasks = Get-SN_SCTASK -AssignmentGroup $assigned_group -CategoryItem $category_item -ShortDescription $short_desc
    }
    catch { WriteLog "Error getting list of tickets from ServiceNow, Manage-SN_Tickets script terminated: $($_.Exception.Message)" "Fail"; exit 20 }

    #Prosessing TASKS
    foreach ($task in $Active_tasks) {
        $tasknumber = $null
        $state = $null
        $assigned_to = $null
        #Process if request exists
        if ($task.request_item.value ) {
            $tasknumber = $($task.number.value)
            $state = [int]$task.state.value
            $assigned_to = $task.assigned_to.value

            ###################### new ticket #######################
            If ((($state -eq 1) -and($assigned_to -eq '')) -OR(($state -eq 2) -and($assigned_to -ne $ID_service_mulesoft))) {
                If ($Danger) { Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote "Stage 1:SIMULATION automated processing started" -assigned_to $ID_service_mulesoft -state '-5' }
                #$counter--
                #Check attachments close bad tickets
                WriteLog "Getting list of all attachments..." "Info"
                $attachments_Uri = "$Service_Now_URI/attachment?sysparm_query=table_sys_id=$($TASK.request_item.value)"
                #GET list of attachments
                $attachments = $($(Invoke-WebRequest -Uri $attachments_uri -headers $Headers -usebasicparsing).content | ConvertFrom-JSON).result
                # number of attachments validation
                if ($attachments.count -ne 1) {
                    WriteLog "Task processing skipped: Wrong number of attachments: $($attachments.count)." "Fail"
                    If ($Danger) {
                        Update-SN_RITM -RITMID $task.request_item.value -comments "Wrong number of files attached - $($attachments.count). Please resubmit and attach ONE FILE 'Devices.txt' with list of devicenames."
                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -assigned_to $ID_service_mulesoft -state '4'
                    }
                    Continue
                }

                # attachment extension validation
                if ($attachments.file_name -notlike '*.txt') {
                    WriteLog "Task processing skipped: Attached file [$($attachments.file_name)] has incorrect extension. Only TXT allowed." "Fail"
                    If ($Danger) {
                        Update-SN_RITM -RITMID $task.request_item.value -comments "Attached file [$($attachments.file_name)] has incorrect extension. Only TXT allowed."
                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -assigned_to $ID_service_mulesoft -state '4'
                    }
                    Continue
                }

                #Download the attachment

                try {
                    $DownloadDir = Join-Path -Path $scriptRoot -ChildPath 'Attachments'
                    if (-not (Test-Path -Path $DownloadDir)) { New-Item -Path $DownloadDir -ItemType Directory -Force | Out-Null }

                    #$DownloadAttch=Join-Path -Path $DownloadDir -ChildPath $DownloadedFileName
                    #$SanitizedFileName = ("$($attachments.file_name)" -replace '[^a-zA-Z0-9.]', '')

                    $DownloadedFileName = "$($task.number.value)" + ".txt"
                    $DeviceNamesFile = Join-Path -Path $DownloadDir -ChildPath $DownloadedFileName

                    WriteLog "Downloading file... $($DownloadedFileName)" "Info"         
                    #$Image_File = 
                    (Invoke-WebRequest -usebasicparsing -uri "$Service_Now_URI/attachment$(($attachments.download_link -split "attachment")[1])" -headers $headers).Content | Out-File -FilePath $DeviceNamesFile -Encoding UTF8
                    If (test-path $DeviceNamesFile) { WriteLog "File downloadeded successfully to: $($DeviceNamesFile)" "Info" }
                    else {
                        WriteLog "Task processing skipped: Downloadeded file not found: $($DeviceNamesFile)" "Fail"
                        If ($Danger) {
                            Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote "Task processing skipped: Downloadeded file not found: $($DeviceNamesFile)" -assigned_to $ID_service_mulesoft -state '-5'
                        }
                        Continue
                    }
                } 
                catch {
                    WriteLog "Task processing skipped: General error downloading file: $($_.Exception.Message)" "Fail"
                    If ($Danger) { Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote "Task processing skipped: General error downloading file: $($_.Exception.Message)" -assigned_to $ID_service_mulesoft -state '-5' }            
                    Continue
                }

                #Process dry cleanup
                #Call Remove-ObsoleteDevices_vx.x.x.ps1 and capture the return value
                WriteLog "Processing SIMULATION device(s) disabling/removal..." "Info"
                $RODLog_FileName = $($task.number.value) + "_SIMULATION_Remove-Devices_$($timestamp).log"
                $RODLog_FilePath = "D:\APPS\Remove-ObsoleteDevices\Logs\" + $RODLog_FileName

                #dryRun
                $RODscript_result = & "$scriptRoot\Remove-ObsoleteDevices_v1.1.2.ps1" `
                    -ClientId "$ClientId" `
                    -TenantId "$TenantId" `
                    -ClientSecret "$ClientSecret" `
                    -TicketNumber $($task.number.value) `
                    -DeviceListPath "$DeviceNamesFile" `
                    -LogFilePath "$RODLog_FilePath" `
                    -DefaultSite $DefaultSite `
                    -DefaultFQDN $DefaultFQDN `
                    -MaxDevices $MaxDevices `




                #For Success process 
                If ($RODscript_result.ExitCode -eq 0) {
                    #check if NullDev detected
                    If ($RODscript_result.NullDev -eq 0) { $comm = "SIMULATION: Automation execution finished with $($RODscript_result.N_err) errors and $($RODscript_result.N_wrn) warnings..`n$($RODscript_result.N_Succ) device(s) are disabled/removed: `n$($RODscript_result.SuccessDevices)" }
                    else { $comm = "SIMULATION: Automation execution finished with $($RODscript_result.N_err) errors and $($RODscript_result.N_wrn) warnings..`n$($RODscript_result.N_Succ) device(s) are disabled/removed: `n$($RODscript_result.SuccessDevices)`n$($RODscript_result.NullDev) device(s) do not exist in EntraID, AD, Intune, or SCCM: `n$($RODscript_result.NullDevices)" }
                    If ($Danger) {
                        #$attRODlog = 
                        Add-SNAttachment -SCTASKID $task.sys_id.value -File $RODLog_FilePath
                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote $comm
                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote "To proceed further with real actions:`n1. Review attached log-file $RODLog_FileName`n2. Click 'Reopen Task' to change ticket status to 'Work in progress'. After that automation will continue your request processing."

                        #Manage approval code 
                        If ($RODscript_result.AprCode) { $CodeComm = "Approval Code:" + $RODscript_result.AprCode }
                        else { $CodeComm = "Something went wrong...No ApprovalCode received despite executed OK." }
                        #Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote $CodeComm                    

                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -assigned_to $ID_service_mulesoft -state "-5"

                        #TODO: ASSIGN TO REQUESTOR TO CHECK
                        #$attRODlog = Add-SNAttachment -RITM_ID $task.sys_id.value -File $RODLog_FilePath
                        #Update-SN_RITM -RITM $task.sys_id.value -comments "check and approve" -assigned_to REQUESTOR -state "WAITFOR"

                    }
                    WriteLog $comm "Done"
                }


                #For Failed/warning process add comments and logs
                else {
                    $comm = "SIMULATION: Automation execution FAILED with $($RODscript_result.N_err) errors and $($RODscript_result.N_wrn) warnings.`n$($RODscript_result.N_Succ) device(s) disabled/removed: `n$($RODscript_result.SuccessDevices)`n$($RODscript_result.N_wrn) device(s) with warnings: `n$($RODscript_result.WarnedDevices)`n$($RODscript_result.N_err) device(s) with errors: `n$($RODscript_result.FailedDevices)`nCheck log-file for details: $($RODLog_FileName)"
                    If ($Danger) {
                        #$attRODlog = 
                        Add-SNAttachment -SCTASKID $task.sys_id.value -File $RODLog_FilePath
                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote $comm -assigned_to $ID_service_mulesoft -state "-5"
                    }
                    WriteLog $comm "Warn"
                }





            }


            ###################### work in progress ticket ##########
            ###################### DANGER - real device removal #####
            If (($state -eq 2) -and($assigned_to -eq $ID_service_mulesoft)) {

                If ($Danger) { Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote "Stage 2:DEVICE REMOVAL automated processing started" -assigned_to $ID_service_mulesoft -state '-5' }

                #Open downloaded attachment
                try {
                    $DownloadDir = Join-Path -Path $scriptRoot -ChildPath 'Attachments'
                    $DownloadedFileName = $task.number.value + ".txt"
                    $DeviceNamesFile = Join-Path -Path $DownloadDir -ChildPath $DownloadedFileName

                    WriteLog "Opening file... $($DownloadedFileName)" "Info"         

                    If (test-path $DeviceNamesFile) { WriteLog "File found: $($DeviceNamesFile)" "Info" }
                    else {
                        $comment = "Task processing skipped: Downloaded file not found: $($DeviceNamesFile)"
                        WriteLog $comment "Fail"
                        If ($Danger) { Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote $comment -assigned_to $ID_service_mulesoft -state '-5' }
                        Continue
                    }
                } 
                catch {
                    $comment = "Task processing skipped: General error opening DeviceNames file: $($_.Exception.Message)"
                    WriteLog  $comment "Fail"
                    If ($Danger) { Update-SN_SCTASK -SCTASKID $task.sys_id.value -Worknote $comment -assigned_to $ID_service_mulesoft -state '-5' }            
                    Continue
                }

                #Process  cleanup
                #Call Remove-ObsoleteDevices_vx.x.x.ps1 and capture the return value
                WriteLog "Processing device(s) disabling/removal..." "Info"
                $RODLog_FileName = $($task.number.value) + "_Remove-Devices_$($timestamp).log"
                $RODLog_FilePath = "D:\APPS\Remove-ObsoleteDevices\Logs\" + $RODLog_FileName


                $RODscript_result = & "$scriptRoot\Remove-ObsoleteDevices_v1.1.2.ps1" `
                    -ClientId "$ClientId" `
                    -TenantId "$TenantId" `
                    -ClientSecret "$ClientSecret" `
                    -TicketNumber $($task.number.value) `
                    -DeviceListPath "$DeviceNamesFile" `
                    -LogFilePath "$RODLog_FilePath" `
                    -DefaultSite $DefaultSite `
                    -DefaultFQDN $DefaultFQDN `
                    -MaxDevices $MaxDevices `
                    -Danger



                #For Success process close ticket
                If ($RODscript_result.ExitCode -eq 0) {
                    #check if NullDev detected
                    If ($RODscript_result.NullDev -eq 0) { $comm = "Automation execution finished with $($RODscript_result.N_err) errors and $($RODscript_result.N_wrn) warnings..`n$($RODscript_result.N_Succ) device(s) are disabled/removed: `n$($RODscript_result.SuccessDevices)" }
                    else { $comm = "Automation execution finished with $($RODscript_result.N_err) errors and $($RODscript_result.N_wrn) warnings..`n$($RODscript_result.N_Succ) device(s) are disabled/removed: `n$($RODscript_result.SuccessDevices)`n$($RODscript_result.NullDev) device(s) do not exist in EntraID, AD, Intune, or SCCM: `n$($RODscript_result.NullDevices)" }
                    If ($Danger) {
                        #TODO attach to RITM
                        Update-SN_RITM -RITMID $task.request_item.value -comments $comm
                        #$attRODlog = 
                        Add-SNAttachment -RITMID $task.request_item.value -File $RODLog_FilePath
                        #closeSCTASK&automaticallyRITM
                        #$attRODlog = 
                        Add-SNAttachment -SCTASKID $task.sys_id.value -File $RODLog_FilePath
                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -worknote $comm -assigned_to $ID_service_mulesoft -state '3'

                    }

                    Remove-item $DeviceNamesFile -force -recurse 
                    WriteLog $comm "Done"
                }


                #For Failed/warning process add comments and logs
                else {
                    $comm = "Automation execution FAILED with $($RODscript_result.N_err) errors and $($RODscript_result.N_wrn) warnings.`n$($RODscript_result.N_Succ) device(s) disabled/removed: `n$($RODscript_result.SuccessDevices)`n$($RODscript_result.N_wrn) device(s) with warnings: `n$($RODscript_result.WarnedDevices)`n$($RODscript_result.N_err) device(s) with errors: `n$($RODscript_result.FailedDevices)`nCheck log-file for details: $($RODLog_FileName)"
                    If ($Danger) {
                        #$attRODlog = 
                        Add-SNAttachment -SCTASKID $task.sys_id.value -File $RODLog_FilePath
                        Update-SN_SCTASK -SCTASKID $task.sys_id.value -worknote $comm -assigned_to $ID_service_mulesoft -state "-5"
                    }
                    WriteLog $comm "Warn"
                }


                

            }

        }
    }

    ################## finish area #########################
    #All tasks in queue processed, exitting... #############
    $tasknumber = ''
    WriteLog "All tasks in queue processed, script closed" "Done"
    exit 0

}

catch {
    WriteLog "Processing tickets general error, Manage-SN_Tickets script terminated: $($_.Exception.Message)" "Fail"
    Exit 10
}
