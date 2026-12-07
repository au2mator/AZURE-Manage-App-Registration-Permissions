#########
# au2mator PS Services
# Type: PowerShell Question
#
# Title: AZURE - GetCurrentPermissions
#
# v 1.0 Initial Release
#
# Init Release: 07.12.2026
# Last Update: 07.12.2026
# Code Template V 2.0
#
# URL: https://click.au2mator.com/QuestionPS/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=PS1
# Github: https://github.com/au2mator/AZURE-Manage-App-Registration-Permissions
#
# PreReq: au2mator 5.0.8 or higher required
#
# Part of the au2mator App Registration Management solution
#
# au2mator is happy to support you with your Automation
# Contact us here: https://au2mator.com/premier-services/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=PS1
#
#################

#region  InputParamaters
param ($au2matorhook)
$jsondata = $au2matorhook | ConvertFrom-Json
#endregion  InputParamaters

#region BasicVariables
#region BasicVariables_LogSettings
[string]$a2m_LogPath = "C:\_SCOworkingDir\TFS\PS-Services\AZURE - Manage App Registration Permissions\Logs"
[string]$a2m_LogfileName = "Question-GetCurrentPermissions"
[string]$a2m_LogLocation = "Local" #Azure, Hybrid, Local
[string]$a2m_LogLevel = "DEBUG" #DEBUG, INFO, WARNING, ERROR
[int]$a2m_LogDeleteAfterDays = 30
#endregion BasicVariables_LogSettings

[string]$a2m_FallbackLanguage = "EN" #EN and DE supported

#region BasicVariables_Authentication
# https://click.au2mator.com/PSCreds/?utm_source=github&utm_medium=social&utm_campaign=PS_Template&utm_content=PS1
[string]$a2m_Authentication = "KeyVault" #KeyVault, Stored, Other

### KeyVault Settings
if ($a2m_Authentication -eq "KeyVault") {
    $global:a2m_AZKeyVaultResponse = $null #do not Change
    [string]$a2m_AZKeyVaultName = "<YOUR-KEYVAULT>" #your KeyVault Name
    [string]$a2m_AZKeyVaultEnvironment = "Hybrid" #Hybrid, Cloud
    [string]$a2m_AZKeyVaultEnvironmentHybrid = "AzureVM" #AzureArc, AzureVM
}

## Stored
if ($a2m_Authentication -eq "Stored") {
    [string]$a2m_CredentialStorePath = "C:\_SCOworkingDir\TFS\PS-Services\CredentialStore"
}
#endregion BasicVariables_Authentication
#endregion BasicVariables


#region Functions
function Write-au2matorLog {
    [CmdletBinding()]
    param (
        [ValidateSet('DEBUG', 'INFO', 'WARNING', 'ERROR')]
        [string]$Type,
        [string]$Text
    )
    if ($a2m_LogLevel -eq "DEBUG" -and ($Type -eq "DEBUG" -or $Type -eq "INFO" -or $Type -eq "WARNING" -or $Type -eq "ERROR")) { $Logging = $true }
    elseif ($a2m_LogLevel -eq "INFO" -and ($Type -eq "INFO" -or $Type -eq "WARNING" -or $Type -eq "ERROR")) { $Logging = $true }
    elseif ($a2m_LogLevel -eq "WARNING" -and ($Type -eq "WARNING" -or $Type -eq "ERROR")) { $Logging = $true }
    elseif ($a2m_LogLevel -eq "ERROR" -and $Type -eq "ERROR") { $Logging = $true }
    else { $Logging = $false }

    if ($Logging) {
        if ($a2m_LogLocation -eq "Local" -or $a2m_LogLocation -eq "Hybrid") {
            if (!(Test-Path -Path $a2m_LogPath)) { try { $null = New-Item -Path $a2m_LogPath -ItemType Directory } catch { } }
            [string]$logFile = '{0}\{1}_{2}.log' -f $a2m_LogPath, $(Get-Date -Format 'yyyyMMdd'), $a2m_LogfileName
            Out-File -FilePath $logFile -Append -InputObject ('{0}: <{1}> {2}' -f $(Get-Date -Format dd.MM.yyyy-HH:mm:ss), $Type, $Text) -Encoding utf8
        }
        if ($a2m_LogLocation -eq "Hybrid" -or $a2m_LogLocation -eq "Azure") {
            $logEntry = '{0}: <{1}> {2}' -f $(Get-Date -Format yyyyMMdd_HHmmss), $Type, $Text
            switch ($Type) {
                INFO { Write-Verbose $logEntry }; WARNING { Write-Warning $logEntry }
                ERROR { Write-Error $logEntry }; DEBUG { Write-Verbose $logEntry }
                Default { Write-Verbose $logEntry }
            }
        }
    }
}

function Get-AZKeyVaultSecret {
    param ([string]$SecretName)
    $ResourceURL = "https://vault.azure.net/&api-version=2021-02-01"
    if ($null -eq $global:a2m_AZKeyVaultResponse) {
        if ($a2m_AZKeyVaultEnvironment -eq "Hybrid") {
            if ($a2m_AZKeyVaultEnvironmentHybrid -eq "AzureArc") {
                $endpoint = "http://localhost:40342/metadata/identity/oauth2/token?resource=$ResourceURL"
                try { Invoke-WebRequest -Method GET -Uri $endpoint -Headers @{Metadata = 'True' } -UseBasicParsing }
                catch { $wwwAuthHeader = $_.Exception.Response.Headers["WWW-Authenticate"] }
                if ($wwwAuthHeader -match "Basic realm=.+") { $secretFile = ($wwwAuthHeader -split "Basic realm=")[1] }
                $secret = cat -Raw $secretFile
                $global:a2m_AZKeyVaultResponse = [System.Text.Encoding]::Default.GetString((Invoke-WebRequest -Method GET -Uri $endpoint -Headers @{Metadata = 'True'; Authorization = "Basic $secret" } -UseBasicParsing).RawContentStream.ToArray()) | ConvertFrom-Json
            }
            elseif ($a2m_AZKeyVaultEnvironmentHybrid -eq "AzureVM") {
                $endpoint = "http://169.254.169.254/metadata/identity/oauth2/token?resource=$ResourceURL"
                $global:a2m_AZKeyVaultResponse = [System.Text.Encoding]::Default.GetString((Invoke-WebRequest -Method GET -Uri $endpoint -Headers @{Metadata = 'True' } -UseBasicParsing).RawContentStream.ToArray()) | ConvertFrom-Json
            }
        }
        else {
            $global:a2m_AZKeyVaultResponse = [System.Text.Encoding]::Default.GetString((Invoke-WebRequest -UseBasicParsing -Uri "$($env:IDENTITY_ENDPOINT)?resource=$resourceURL" -Method 'GET' -Headers @{'X-IDENTITY-HEADER' = "$env:IDENTITY_HEADER"; 'Metadata' = 'True' }).RawContentStream.ToArray()) | ConvertFrom-Json
        }
    }
    $token = $global:a2m_AZKeyVaultResponse.access_token
    $Return = Invoke-RestMethod -Uri "https://$($a2m_AZKeyVaultName).vault.azure.net/secrets/$($SecretName)?api-version=7.4" -Method GET -Headers @{Authorization = "Bearer $($token)" }
    return $return.value
}

function Get-AzureResourcePaging {
    param ($URL, $AuthHeader)
    $Response = Invoke-RestMethod -Method GET -Uri $URL -Headers $AuthHeader
    $Resources = $Response.value
    $ResponseNextLink = $Response."@odata.nextLink"
    while ($null -ne $ResponseNextLink) {
        $Response = (Invoke-RestMethod -Uri $ResponseNextLink -Headers $AuthHeader -Method Get)
        $ResponseNextLink = $Response."@odata.nextLink"
        $Resources += $Response.value
    }
    return $Resources
}

Function Get-EndUserText {
    [CmdletBinding()]
    Param(
        [string]$Language,
        [ValidateSet('NoApiFound', 'NoPermissionsFound', 'ErrorAuth', 'ErrorGetData')]
        [string]$Key
    )
    $Phrases_DE = @{
        "NoApiFound"         = "Es wurde keine API gefunden. Bitte kontaktieren Sie den Helpdesk."
        "NoPermissionsFound" = "Keine API-Berechtigungen gefunden."
        "ErrorAuth"          = "Fehler bei der Authentifizierung mit MS Graph API. Bitte kontaktieren Sie den Helpdesk."
        "ErrorGetData"       = "Fehler beim Abrufen der Daten. Bitte kontaktieren Sie den Helpdesk."
    }
    $Phrases_EN = @{
        "NoApiFound"         = "No API found. Please contact the helpdesk."
        "NoPermissionsFound" = "No API permissions found."
        "ErrorAuth"          = "Authentication error with MS Graph API. Please contact the helpdesk."
        "ErrorGetData"       = "Error retrieving data. Please contact the helpdesk."
    }
    $MailPhrases = Get-Variable "Phrases_$($Language)" -ValueOnly -ErrorAction SilentlyContinue
    if (-not $MailPhrases) { $MailPhrases = $Phrases_EN }
    return $MailPhrases[$Key]
}
#endregion Functions


#region CustomVariables
## MS Graph API App Registration, same credentials as the service script
$MSGRAPHAPI_BaseURL = "https://graph.microsoft.com/v1.0"

if ($a2m_Authentication -eq "KeyVault") {
    $AppRegGraph_clientId = Get-AZKeyVaultSecret -SecretName "AppRegManagement-clientID" #Change with your KeyVault Secret
    $AppRegGraph_clientSecret = Get-AZKeyVaultSecret -SecretName "AppRegManagement-clientSecret" #Change with your KeyVault Secret
    $AppRegGraph_tenantID = Get-AZKeyVaultSecret -SecretName "AppRegManagement-tenantID" #Change with your KeyVault Secret
}

if ($a2m_Authentication -eq "Stored") {
    $AppRegGraphCred_File = "AppRegManagementCred.xml" #Object with the properties clientId, clientSecret, tenantID
    $AppRegGraphCred = Import-CliXml -Path (Get-ChildItem -Path $a2m_CredentialStorePath -Filter $AppRegGraphCred_File).FullName
    $AppRegGraph_clientId = $AppRegGraphCred.clientId
    $AppRegGraph_clientSecret = $AppRegGraphCred.clientSecret
    $AppRegGraph_tenantID = $AppRegGraphCred.tenantID
}

if ($a2m_Authentication -eq "Other") {
    $AppRegGraph_clientId = Get-AutomationVariable -Name "AppRegManagement-clientID" #Change with your Automation Variable
    $AppRegGraph_clientSecret = Get-AutomationVariable -Name "AppRegManagement-clientSecret" #Change with your Automation Variable
    $AppRegGraph_tenantID = Get-AutomationVariable -Name "AppRegManagement-tenantID" #Change with your Automation Variable
}
#endregion CustomVariables


#region Script
Write-au2matorLog -Type INFO -Text "Start Script"

# Determine language upfront
if ($jsondata.Internal.Language.length -gt 0) { $f_Language = $jsondata.Internal.Language.ToUpper() }
else { $f_Language = $a2m_FallbackLanguage.ToUpper() }


# Returns all current API permissions (requiredResourceAccess) of the selected App Registration.
# Reads the App Reg from the previous question via $jsondata.c_AppReg ("App Name (ObjectID)", the last GUID is the ObjectID).
# Returns: id (resourceAppId|permissionId), displayName = "APIName - PermissionName (Type)"
# Used for the Remove action - the user selects which permission to remove.
$guidPattern = "[0-9a-fA-F]{8}\-[0-9a-fA-F]{4}\-[0-9a-fA-F]{4}\-[0-9a-fA-F]{4}\-[0-9a-fA-F]{12}"
$SelectedAppRegObjectId = ([Regex]::Matches([string]$jsondata.c_AppReg, $guidPattern) | Select-Object -Last 1).Value
Write-au2matorLog -Type INFO -Text "Selected App Reg ObjectID: $SelectedAppRegObjectId"

if ([string]::IsNullOrEmpty($SelectedAppRegObjectId)) {
    Write-au2matorLog -Type ERROR -Text "No App Registration selected."
    return (Get-EndUserText -Language $f_Language -Key "ErrorGetData")
}

try {
    Write-au2matorLog -Type INFO -Text "TRY to authenticate with MS GRAPH API"
    $token_Body = @{
        Grant_Type    = "client_credentials"
        Scope         = "https://graph.microsoft.com/.default"
        Client_Id     = $AppRegGraph_clientId
        Client_Secret = $AppRegGraph_clientSecret
    }
    $token_Response = Invoke-RestMethod -Uri "https://login.microsoftonline.com/$AppRegGraph_tenantID/oauth2/v2.0/token" -Method POST -Body $token_Body
    $token_Header = @{
        "Authorization" = "Bearer $($token_Response.access_token)"
        "Content-type"  = "application/json"
    }
    Write-au2matorLog -Type INFO -Text "Received Bearer Token"

    try {
        Write-au2matorLog -Type INFO -Text "TRY to get App Reg and its permissions"
        $AppRegObject = Invoke-RestMethod -Method GET -Uri "$MSGRAPHAPI_BaseURL/applications/$SelectedAppRegObjectId" -Headers $token_Header
        Write-au2matorLog -Type INFO -Text "App Reg: $($AppRegObject.displayName)"

        $PermissionList = @()

        foreach ($resourceAccess in $AppRegObject.requiredResourceAccess) {
            $resourceAppId = $resourceAccess.resourceAppId

            # Resolve API name via Service Principal
            try {
                $SP = Invoke-RestMethod -Method GET -Uri "$MSGRAPHAPI_BaseURL/servicePrincipals?`$filter=appId eq '$resourceAppId'" -Headers $token_Header
                $APIName = if ($SP.value -and $SP.value.Count -gt 0) { $SP.value[0].displayName } else { $resourceAppId }
                $SPObject = if ($SP.value -and $SP.value.Count -gt 0) { $SP.value[0] } else { $null }
            }
            catch {
                $APIName = $resourceAppId
                $SPObject = $null
            }

            foreach ($perm in $resourceAccess.resourceAccess) {
                $permId = $perm.id
                $permType = $perm.type  # Role = Application, Scope = Delegated

                # Resolve permission name
                $permName = $permId
                if ($SPObject) {
                    if ($permType -eq "Role") {
                        $match = $SPObject.appRoles | Where-Object { $_.id -eq $permId }
                        if ($match) { $permName = $match.value }
                    }
                    elseif ($permType -eq "Scope") {
                        $match = $SPObject.oauth2PermissionScopes | Where-Object { $_.id -eq $permId }
                        if ($match) { $permName = $match.value }
                    }
                }

                $typeLabel = if ($permType -eq "Role") { "Application" } else { "Delegated" }

                $PermissionList += [PSCustomObject]@{
                    id          = "$resourceAppId|$permId"
                    displayName = "$APIName - $permName ($typeLabel)"
                }
            }
        }

        if ($PermissionList.Count -eq 0) {
            Write-au2matorLog -Type WARNING -Text "No permissions found"
            $Return = Get-EndUserText -Language $f_Language -Key "NoPermissionsFound"
        }
        else {
            Write-au2matorLog -Type INFO -Text "Found $($PermissionList.Count) permission(s)"
            $Return = $PermissionList | Sort-Object displayName
        }
    }
    catch {
        Write-au2matorLog -Type ERROR -Text "Error getting permissions: $($_.Exception.Message)"
        $Return = Get-EndUserText -Language $f_Language -Key "ErrorGetData"
    }
}
catch {
    Write-au2matorLog -Type ERROR -Text "Failed to authenticate with MS GRAPH API: $($_.Exception.Message)"
    $Return = Get-EndUserText -Language $f_Language -Key "ErrorAuth"
}

#endregion Script

return $Return
