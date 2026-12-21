configuration ExecuteScript
{

    Param 
    (
        [Parameter(Mandatory)]
        [String]$DomainName,

        [Parameter(Mandatory)]
        [System.Management.Automation.PSCredential]$Admincreds,

        [Parameter(Mandatory=$true)]
        [String]$DCvmName,

        [Parameter(Mandatory=$true)]
        [String]$CAvmName,
        
        [Parameter(Mandatory=$true)]
        [String]$CAName,
    
        [Parameter(Mandatory=$true)]
        [String]$CDPURL,
    
        [Parameter(Mandatory=$true)]
        [String]$WebenrollURL,

        [Parameter(Mandatory=$true)]
        [String]$demoCertDNSName,

        [Parameter(Mandatory=$true)]
        [String]$keyVaultName,

        [Parameter(Mandatory=$true)]
        [String]$Recipient

    )
    Import-DscResource -ModuleName PSDesiredStateConfiguration, PackageManagement
    [System.Management.Automation.PSCredential ]$DomainCreds = New-Object System.Management.Automation.PSCredential ("${DomainName}\$($Admincreds.UserName)", $Admincreds.Password)

    Node localhost
    {
  
        PackageManagementSource PSGallery
        {
            Ensure              = "Present"
            Name                = "PSGallery"
            ProviderName        = "PowerShellGet"
            SourceLocation      = "https://www.powershellgallery.com/api/v2"
            InstallationPolicy  = "Trusted"
        }

        PackageManagement PSModuleAzAccounts
        {
            Ensure               = "Present"
            Name                 = "Az.Accounts"
            MaximumVersion       = "2.12.1"
            MinimumVersion       = "2.12.1"
            Source               = "PSGallery"
            DependsOn            = "[PackageManagementSource]PSGallery"
        }
    
        PackageManagement PSModuleAzResources
        {
            Ensure               = "Present"
            Name                 = "Az.Resources"
            MaximumVersion       = "6.6.0"
            MinimumVersion       = "6.6.0"
            Source               = "PSGallery"
            DependsOn            = "[PackageManagementSource]PSGallery"
        }

        PackageManagement PSModuleAzCompute
        {
            Ensure               = "Present"
            Name                 = "Az.Compute"
            MaximumVersion        = "5.7.0"
            MinimumVersion        = "5.7.0"
            Source               = "PSGallery"
            DependsOn            = "[PackageManagementSource]PSGallery"
        }

        PackageManagement PSModuleAzStorage
        {
            Ensure               = "Present"
            Name                 = "Az.Storage"
            MaximumVersion        = "5.5.0"
            MinimumVersion        = "5.5.0"
            Source               = "PSGallery"
            DependsOn            = "[PackageManagementSource]PSGallery"
        }

        PackageManagement PSModuleAzKeyVault
        {
            Ensure               = "Present"
            Name                 = "Az.KeyVault"
            MaximumVersion       = "4.9.2"
            MinimumVersion       = "4.9.2"
            Source               = "PSGallery"
            DependsOn            = "[PackageManagementSource]PSGallery"
        }

        PackageManagement PSModuleADCSTemplate
        {
            Ensure               = "Present"
            Name                 = "ADCSTemplate"
            Source               = "PSGallery"
            DependsOn            = "[PackageManagementSource]PSGallery"
        }

        PackageManagement PSModulePSPKI
        {
            Ensure               = "Present"
            Name                 = "PSPKI"
            Source               = "PSGallery"
            DependsOn            = "[PackageManagementSource]PSGallery"
        }

        WindowsFeature ADPS
        {
            Name        = "RSAT-AD-PowerShell"
            Ensure      = "Present"
        }

        script 'ExecuteScript'
        {
            PsDscRunAsCredential = $DomainCreds
            GetScript       = { return @{result = 'result'} }
            TestScript      = { return $false }
            SetScript       = {

                $ScriptFolder = "c:\temp\script"
                New-Item -Path $ScriptFolder -ItemType Directory -Force | Out-Null
                $ScriptPath = Join-Path $ScriptFolder "InstallEntRootCA.ps1"
                $MailViewerPath = Join-Path $ScriptFolder "MailViewer.ps1"
                $ScriptURL = "https://raw.githubusercontent.com/Azure/certlc/main/.scripts/InstallEntRootCA.ps1"
                $MailViewerURL = "https://raw.githubusercontent.com/Azure/certlc/main/DemoTools/MailViewer.ps1"

                Invoke-WebRequest -Uri $ScriptURL -OutFile $ScriptPath -UseBasicParsing -ErrorAction Stop
                Invoke-WebRequest -Uri $MailViewerURL -OutFile $MailViewerPath -UseBasicParsing -ErrorAction Stop

                # Update these pins in the same change as their source scripts.
                $ExpectedHashes = @{
                    "InstallEntRootCA.ps1" = "4270a001e81f5fcc7b27871e7e9e2da67ac1545d67fe171404060bc899cbd9f2"
                    "MailViewer.ps1" = "17304fcdbb95cc7aba42b616b1aa14c9ac5cc0ffb0de058c5f7b36b204d65e0d"
                }
                foreach ($download in @(
                    @{ Path = $ScriptPath; Name = "InstallEntRootCA.ps1" },
                    @{ Path = $MailViewerPath; Name = "MailViewer.ps1" }
                )) {
                    $actualHash = (Get-FileHash -LiteralPath $download.Path -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
                    if ($actualHash -ne $ExpectedHashes[$download.Name]) {
                        throw "SHA-256 verification failed for downloaded $($download.Name)."
                    }
                }

                #add link to default desktop
                $desktopPath = 'C:\Users\Public\Desktop'
                $shortcutPath = Join-Path $desktopPath 'MailViewer.lnk'
                
                $WshShell = New-Object -comObject WScript.Shell
                $Shortcut = $WshShell.CreateShortcut($shortcutPath)
                $Shortcut.TargetPath = "powershell.exe"
                $Shortcut.Arguments = " -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$MailViewerPath`""
                $iconPath = "$env:SystemRoot\explorer.exe,13"  # 13 is the index of the mail icon
                $Shortcut.IconLocation = $iconPath
                $Shortcut.Save()

                $installerParameters = @{
                    DCvmName = $using:DCvmName
                    CAvmName = $using:CAvmName
                    CAName = $using:CAName
                    CDPURL = $using:CDPURL
                    WebenrollURL = $using:WebenrollURL
                    demoCertDNSName = $using:demoCertDNSName
                    keyVaultName = $using:keyVaultName
                    Recipient = $using:Recipient
                }
                & $ScriptPath @installerParameters

            }            
        }
    
    } 
    
}