# Manage API Permissions of an Azure App Registration with PowerShell and the au2mator Self-Service Portal

A ready-to-use PowerShell service for the **au2mator Self-Service Portal**: add API permissions (application and delegated) to an Azure (Microsoft Entra ID) App Registration or remove a permission. Owners or help desk staff pick the App Registration, the API and the permissions in a portal form, au2mator starts the script in your Microsoft automation environment, and the result is reported back in the portal and by mail.

> Part of the au2mator **App Registration Management** solution - see [au2mator.com/premier-services](https://au2mator.com/premier-services/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme) for the complete bundle (request, approval, owner management, permissions, expiry notifications and reports).

## What it does

- **Add**: adds the selected application permissions (app roles) and delegated permissions (scopes) of one API to the App Registration (`requiredResourceAccess`). Permissions which are already there are skipped.
- **Remove**: removes one permission from the App Registration. If it was the last permission of that API, the API entry is removed too.
- The script only changes the **configured** permissions. It does **not** grant admin consent - an administrator still has to grant consent (by design, the result text says so).
- Takes the following input from the portal form: `c_AppReg`, `c_Action`, `c_APIName`, `c_APIApplicationPermissions`, `c_APIDelegatedPermissions`, `c_PermissionToRemove`.
- Mails in English and German (language of the requester, fallback `EN`), via Microsoft Graph or SMTP.
- Writes a log file for every request, including the request ID and the service name.
- Fills the form with the helper scripts `Question-GetAppRegs.ps1`, `Question-GetAPIs.ps1`, `Question-GetAPIApplicationPermissions.ps1`, `Question-GetAPIDelegatedPermissions.ps1`, `Question-GetCurrentPermissions.ps1`.

## How it works

1. A user opens the service in the au2mator Self-Service Portal, selects the App Registration and the action.
   - *Add*: selects the API (e.g. `Microsoft Graph`) and the application and/or delegated permissions.
   - *Remove*: selects one of the current permissions of the App Registration.
   An approval step is optional (and recommended).
2. au2mator runs the PowerShell script and passes the form values as `c_*` parameters together with the au2mator Hook.
3. The script updates `requiredResourceAccess` of the App Registration with Microsoft Graph.
4. The portal shows the result of the request; the requester gets a mail.

## Requirements

- au2mator Self-Service Portal **5.0.8 or higher** (the script uses the au2mator Hook).
- An App Registration in Microsoft Entra ID for the scripts with these **Microsoft Graph application permissions** (admin consent):
  - `Application.ReadWrite.All` - read and update App Registrations, read service principals (APIs and their permissions).
  - Only for `Question-GetAppRegs.ps1` in the owner mode (see below): `User.Read.All` to read the apps owned by the requester.
  - If you only use the question scripts with a separate read-only App Registration: `Application.Read.All` is enough there.
- For result mails via Microsoft Graph: an App Registration with `Mail.Send` (application permission, ideally limited with an application access policy to the sender mailbox).
- Credentials in Azure Key Vault (default), the au2mator credential store or Azure Automation variables (`$a2m_Authentication` = `KeyVault`, `Stored` or `Other`).
- Only for the owner mode of `Question-GetAppRegs.ps1`: the PowerShell module `ActiveDirectory` on the au2mator server (to resolve the requester's UPN).

## Input parameters of the portal service

| Parameter | Question type | Meaning |
|---|---|---|
| `c_AppReg` | PowerShell question `Question-GetAppRegs.ps1` | App Registration, format `Name (ObjectID)` |
| `c_Action` | Dropdown with the values `Add` and `Remove` | Action |
| `c_APIName` | PowerShell question `Question-GetAPIs.ps1` (only for *Add*) | API display name, e.g. `Microsoft Graph` |
| `c_APIApplicationPermissions` | PowerShell question `Question-GetAPIApplicationPermissions.ps1`, multi select (only for *Add*) | Application permissions, `;` separated |
| `c_APIDelegatedPermissions` | PowerShell question `Question-GetAPIDelegatedPermissions.ps1`, multi select (only for *Add*) | Delegated permissions, `;` separated |
| `c_PermissionToRemove` | PowerShell question `Question-GetCurrentPermissions.ps1` (only for *Remove*), value column `id` | Permission to remove, format `resourceAppId\|permissionId` |

The permission questions read the previous answers from the au2mator Hook (`c_APIName`, `c_AppReg`), so keep these question names.
`Question-GetAppRegs.ps1` lists **all** App Registrations of the tenant when the au2mator service name ends with `(Admin)`, otherwise only the App Registrations **owned by the requester**.

## Getting Started

1. [Install and download au2mator Self-Service Portal](https://click.au2mator.com/au2matorInstall/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme)
2. [Configure au2mator to run PowerShell scripts](https://click.au2mator.com/StartWithPowerShell/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme)
3. Download `AZURE - Manage App Registration Permissions.ps1` and all `Question-*.ps1` scripts and save them to your au2mator PowerShell script path (or import the service script as Azure Automation runbook).
4. Create the App Registration with the Graph permissions above and store its credentials (Key Vault secrets `AppRegManagement-clientID`, `AppRegManagement-clientSecret`, `AppRegManagement-tenantID`, or the file `AppRegManagementCred.xml` in your credential store).
5. Edit the variables at the top of all scripts: log path, `$a2m_PortalURL`, `$a2m_Authentication`, Key Vault name (`<YOUR-KEYVAULT>`), mail settings (`$a2m_SMTPSender`, mail credentials).
6. Create the service in au2mator with the questions from the table above; show the *Add* and *Remove* questions depending on `c_Action`.
7. Test it with a test App Registration first.

The au2mator Self-Service Portal starts processes in your Microsoft automation engines: [System Center Orchestrator](https://au2mator.com/scorch-automation/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme), [Azure Automation](https://au2mator.com/azure-automation-self-service/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme) and [PowerShell](https://au2mator.com/powershell-automation-self-service/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme).

## Version history

- v 1.0 Initial Release (07.12.2026), Code Template V 2.0

## FAQ

**Does the script grant admin consent?** No. It only configures the requested permissions. Granting consent stays a deliberate admin step (Entra ID > App registrations > API permissions > Grant admin consent).

**Do I need au2mator to use this script?** The script is built for the au2mator Self-Service Portal. It expects the `c_*` form parameters and the au2mator Hook. You can reuse the Graph calls in your own PowerShell scripts.

**Where do I find more solutions like this?** On the [au2mator App Registration page](https://au2mator.com/application-registration/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme) and in the [au2mator GitHub organization](https://github.com/au2mator).

## Premier Services

au2mator is happy to support you with automation. More information: [au2mator.com/premier-services](https://au2mator.com/premier-services/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme)

## Contribute

Feel free to add features and find or fix bugs. [www.au2mator.com](https://au2mator.com/?utm_source=github&utm_medium=social&utm_campaign=AZURE_ManageAppRegPermissions&utm_content=Readme)

## License

MIT, see [LICENSE](LICENSE).
