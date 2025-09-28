# Active Directory Setup Script for Red Team Lab
# This script configures a Windows Server 2022 domain controller with realistic users and groups

param(
    [string]$DomainName = "LAB.local",
    [string]$NetBIOSName = "LAB",
    [string]$SafeModePassword = "P@ssw0rd123!",
    [string]$DomainAdminPassword = "P@ssw0rd123!",
    [switch]$SkipDCPromo,
    [switch]$Force
)

# Set error action preference
$ErrorActionPreference = "Stop"

# Colors for output
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    Write-Host "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $Message" -ForegroundColor $Color
}

function Write-Success { param([string]$Message) Write-ColorOutput $Message "Green" }
function Write-Error { param([string]$Message) Write-ColorOutput $Message "Red" }
function Write-Warning { param([string]$Message) Write-ColorOutput $Message "Yellow" }
function Write-Info { param([string]$Message) Write-ColorOutput $Message "Cyan" }

# Check if running as administrator
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Install Active Directory Domain Services
function Install-ADDSRole {
    Write-Info "Installing Active Directory Domain Services..."
    
    try {
        Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools
        Write-Success "AD DS role installed successfully"
    }
    catch {
        Write-Error "Failed to install AD DS role: $($_.Exception.Message)"
        throw
    }
}

# Promote server to domain controller
function New-DomainController {
    param(
        [string]$DomainName,
        [string]$NetBIOSName,
        [string]$SafeModePassword
    )
    
    Write-Info "Promoting server to domain controller..."
    
    try {
        # Create secure string for safe mode password
        $securePassword = ConvertTo-SecureString -String $SafeModePassword -AsPlainText -Force
        
        # Install AD DS forest
        Install-ADDSForest `
            -DomainName $DomainName `
            -DomainNetBIOSName $NetBIOSName `
            -ForestMode "Win2016" `
            -DomainMode "Win2016" `
            -SafeModeAdministratorPassword $securePassword `
            -InstallDns:$true `
            -CreateDnsDelegation:$false `
            -DatabasePath "C:\Windows\NTDS" `
            -LogPath "C:\Windows\NTDS" `
            -SysvolPath "C:\Windows\SYSVOL" `
            -Force:$true
            
        Write-Success "Domain controller promotion completed"
    }
    catch {
        Write-Error "Failed to promote domain controller: $($_.Exception.Message)"
        throw
    }
}

# Create organizational units
function New-OrganizationalUnits {
    Write-Info "Creating organizational units..."
    
    $ous = @(
        @{ Name = "Users"; Path = "DC=LAB,DC=local"; Description = "Standard user accounts" },
        @{ Name = "Computers"; Path = "DC=LAB,DC=local"; Description = "Computer accounts" },
        @{ Name = "Groups"; Path = "DC=LAB,DC=local"; Description = "Security groups" },
        @{ Name = "Service Accounts"; Path = "DC=LAB,DC=local"; Description = "Service accounts" },
        @{ Name = "IT"; Path = "OU=Users,DC=LAB,DC=local"; Description = "IT department users" },
        @{ Name = "Sales"; Path = "OU=Users,DC=LAB,DC=local"; Description = "Sales department users" },
        @{ Name = "Finance"; Path = "OU=Users,DC=LAB,DC=local"; Description = "Finance department users" },
        @{ Name = "HR"; Path = "OU=Users,DC=LAB,DC=local"; Description = "HR department users" }
    )
    
    foreach ($ou in $ous) {
        try {
            if (!(Get-ADOrganizationalUnit -Filter "Name -eq '$($ou.Name)'" -SearchBase $ou.Path -ErrorAction SilentlyContinue)) {
                New-ADOrganizationalUnit -Name $ou.Name -Path $ou.Path -Description $ou.Description -ProtectedFromAccidentalDeletion $false
                Write-Success "Created OU: $($ou.Name)"
            }
            else {
                Write-Info "OU already exists: $($ou.Name)"
            }
        }
        catch {
            Write-Warning "Failed to create OU $($ou.Name): $($_.Exception.Message)"
        }
    }
}

# Create security groups
function New-SecurityGroups {
    Write-Info "Creating security groups..."
    
    $groups = @(
        @{ Name = "Domain Admins"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Domain administrators" },
        @{ Name = "Enterprise Admins"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Enterprise administrators" },
        @{ Name = "IT Team"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "IT department staff" },
        @{ Name = "Sales Team"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Sales department staff" },
        @{ Name = "Finance Team"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Finance department staff" },
        @{ Name = "HR Team"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "HR department staff" },
        @{ Name = "Help Desk"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Help desk technicians" },
        @{ Name = "Backup Operators"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Backup operators" },
        @{ Name = "Account Operators"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Account operators" },
        @{ Name = "Server Operators"; Path = "OU=Groups,DC=LAB,DC=local"; Description = "Server operators" }
    )
    
    foreach ($group in $groups) {
        try {
            if (!(Get-ADGroup -Filter "Name -eq '$($group.Name)'" -SearchBase $group.Path -ErrorAction SilentlyContinue)) {
                New-ADGroup -Name $group.Name -GroupScope Global -GroupCategory Security -Path $group.Path -Description $group.Description
                Write-Success "Created group: $($group.Name)"
            }
            else {
                Write-Info "Group already exists: $($group.Name)"
            }
        }
        catch {
            Write-Warning "Failed to create group $($group.Name): $($_.Exception.Message)"
        }
    }
}

# Create user accounts
function New-UserAccounts {
    Write-Info "Creating user accounts..."
    
    $users = @(
        # IT Department
        @{ Username = "john.doe"; Password = "Password123!"; OU = "OU=IT,OU=Users,DC=LAB,DC=local"; Groups = @("IT Team", "Help Desk"); Department = "IT"; Title = "Help Desk Technician" },
        @{ Username = "jane.smith"; Password = "Password123!"; OU = "OU=IT,OU=Users,DC=LAB,DC=local"; Groups = @("IT Team", "Domain Admins"); Department = "IT"; Title = "System Administrator" },
        @{ Username = "mike.wilson"; Password = "Password123!"; OU = "OU=IT,OU=Users,DC=LAB,DC=local"; Groups = @("IT Team", "Backup Operators"); Department = "IT"; Title = "Backup Administrator" },
        
        # Sales Department
        @{ Username = "sarah.johnson"; Password = "Password123!"; OU = "OU=Sales,OU=Users,DC=LAB,DC=local"; Groups = @("Sales Team"); Department = "Sales"; Title = "Sales Manager" },
        @{ Username = "david.brown"; Password = "Password123!"; OU = "OU=Sales,OU=Users,DC=LAB,DC=local"; Groups = @("Sales Team"); Department = "Sales"; Title = "Sales Representative" },
        @{ Username = "lisa.davis"; Password = "Password123!"; OU = "OU=Sales,OU=Users,DC=LAB,DC=local"; Groups = @("Sales Team"); Department = "Sales"; Title = "Account Executive" },
        
        # Finance Department
        @{ Username = "robert.miller"; Password = "Password123!"; OU = "OU=Finance,OU=Users,DC=LAB,DC=local"; Groups = @("Finance Team"); Department = "Finance"; Title = "Financial Analyst" },
        @{ Username = "emily.taylor"; Password = "Password123!"; OU = "OU=Finance,OU=Users,DC=LAB,DC=local"; Groups = @("Finance Team"); Department = "Finance"; Title = "Accountant" },
        
        # HR Department
        @{ Username = "jennifer.anderson"; Password = "Password123!"; OU = "OU=HR,OU=Users,DC=LAB,DC=local"; Groups = @("HR Team"); Department = "HR"; Title = "HR Manager" },
        @{ Username = "chris.thomas"; Password = "Password123!"; OU = "OU=HR,OU=Users,DC=LAB,DC=local"; Groups = @("HR Team"); Department = "HR"; Title = "HR Specialist" },
        
        # Service Accounts
        @{ Username = "svc_backup"; Password = "SvcPass123!"; OU = "OU=Service Accounts,DC=LAB,DC=local"; Groups = @("Backup Operators"); Department = "IT"; Title = "Backup Service Account" },
        @{ Username = "svc_sql"; Password = "SvcPass123!"; OU = "OU=Service Accounts,DC=LAB,DC=local"; Groups = @("Domain Users"); Department = "IT"; Title = "SQL Service Account" },
        @{ Username = "svc_web"; Password = "SvcPass123!"; OU = "OU=Service Accounts,DC=LAB,DC=local"; Groups = @("Domain Users"); Department = "IT"; Title = "Web Service Account" }
    )
    
    foreach ($user in $users) {
        try {
            if (!(Get-ADUser -Filter "SamAccountName -eq '$($user.Username)'" -ErrorAction SilentlyContinue)) {
                # Create secure string for password
                $securePassword = ConvertTo-SecureString -String $user.Password -AsPlainText -Force
                
                # Create user
                New-ADUser `
                    -SamAccountName $user.Username `
                    -UserPrincipalName "$($user.Username)@$DomainName" `
                    -Name "$($user.Username)" `
                    -GivenName ($user.Username.Split('.')[0].Substring(0,1).ToUpper() + $user.Username.Split('.')[0].Substring(1)) `
                    -Surname ($user.Username.Split('.')[1].Substring(0,1).ToUpper() + $user.Username.Split('.')[1].Substring(1)) `
                    -DisplayName "$($user.Username)" `
                    -Path $user.OU `
                    -AccountPassword $securePassword `
                    -ChangePasswordAtLogon $false `
                    -PasswordNeverExpires $true `
                    -Enabled $true `
                    -Department $user.Department `
                    -Title $user.Title
                
                # Add user to groups
                foreach ($group in $user.Groups) {
                    try {
                        Add-ADGroupMember -Identity $group -Members $user.Username
                        Write-Info "Added $($user.Username) to $group"
                    }
                    catch {
                        Write-Warning "Failed to add $($user.Username) to $group"
                    }
                }
                
                Write-Success "Created user: $($user.Username)"
            }
            else {
                Write-Info "User already exists: $($user.Username)"
            }
        }
        catch {
            Write-Warning "Failed to create user $($user.Username): $($_.Exception.Message)"
        }
    }
}

# Configure Group Policy for lab scenarios
function Set-GroupPolicySettings {
    Write-Info "Configuring Group Policy settings..."
    
    try {
        # Import Group Policy module
        Import-Module GroupPolicy -ErrorAction SilentlyContinue
        
        # Create custom GPOs for lab scenarios
        $gpos = @(
            @{ Name = "RedTeam-Lab-Settings"; Description = "Lab-specific security settings for red team exercises" },
            @{ Name = "Weak-Password-Policy"; Description = "Intentionally weak password policy for lab exercises" },
            @{ Name = "Vulnerable-Services"; Description = "Services with vulnerabilities for testing" }
        )
        
        foreach ($gpo in $gpos) {
            try {
                if (!(Get-GPO -Name $gpo.Name -ErrorAction SilentlyContinue)) {
                    New-GPO -Name $gpo.Name -Comment $gpo.Description
                    Write-Success "Created GPO: $($gpo.Name)"
                }
                else {
                    Write-Info "GPO already exists: $($gpo.Name)"
                }
            }
            catch {
                Write-Warning "Failed to create GPO $($gpo.Name): $($_.Exception.Message)"
            }
        }
    }
    catch {
        Write-Warning "Group Policy configuration skipped: $($_.Exception.Message)"
    }
}

# Configure DNS settings
function Set-DNSSettings {
    Write-Info "Configuring DNS settings..."
    
    try {
        # Create DNS zones for lab scenarios
        $zones = @(
            @{ Name = "internal.lab.local"; Type = "Primary" },
            @{ Name = "web.lab.local"; Type = "Primary" }
        )
        
        foreach ($zone in $zones) {
            try {
                if (!(Get-DnsServerZone -Name $zone.Name -ErrorAction SilentlyContinue)) {
                    Add-DnsServerPrimaryZone -Name $zone.Name -ZoneFile "$($zone.Name).dns"
                    Write-Success "Created DNS zone: $($zone.Name)"
                }
                else {
                    Write-Info "DNS zone already exists: $($zone.Name)"
                }
            }
            catch {
                Write-Warning "Failed to create DNS zone $($zone.Name): $($_.Exception.Message)"
            }
        }
        
        # Add DNS records
        $records = @(
            @{ Name = "web-01.internal.lab.local"; Type = "A"; Data = "192.168.100.30" },
            @{ Name = "att-01.internal.lab.local"; Type = "A"; Data = "192.168.100.100" },
            @{ Name = "www.web.lab.local"; Type = "A"; Data = "192.168.1.10" }
        )
        
        foreach ($record in $records) {
            try {
                Add-DnsServerResourceRecordA -Name $record.Name.Split('.')[0] -ZoneName ($record.Name -replace '^[^.]*\.', '') -IPv4Address $record.Data -ErrorAction SilentlyContinue
                Write-Success "Added DNS record: $($record.Name)"
            }
            catch {
                Write-Warning "Failed to add DNS record $($record.Name): $($_.Exception.Message)"
            }
        }
    }
    catch {
        Write-Warning "DNS configuration skipped: $($_.Exception.Message)"
    }
}

# Main setup function
function Start-ADSetup {
    Write-Info "Starting Active Directory setup for Red Team Lab..."
    
    # Check if running as administrator
    if (!(Test-Administrator)) {
        Write-Error "This script must be run as Administrator"
        return
    }
    
    # Install AD DS role if not already installed
    if (!(Get-WindowsFeature -Name AD-Domain-Services | Where-Object { $_.InstallState -eq "Installed" })) {
        Install-ADDSRole
    }
    else {
        Write-Info "AD DS role already installed"
    }
    
    # Promote to domain controller if not already done
    if (!(Get-ADDomain -ErrorAction SilentlyContinue) -and !$SkipDCPromo) {
        New-DomainController -DomainName $DomainName -NetBIOSName $NetBIOSName -SafeModePassword $SafeModePassword
    }
    else {
        Write-Info "Domain controller already configured or skipped"
    }
    
    # Configure domain structure
    New-OrganizationalUnits
    New-SecurityGroups
    New-UserAccounts
    Set-GroupPolicySettings
    Set-DNSSettings
    
    Write-Success "Active Directory setup completed successfully!"
    Write-Info "Domain: $DomainName"
    Write-Info "Users created: Check the user accounts in respective OUs"
    Write-Info "Groups created: Check the Groups OU for security groups"
}

# Run setup
Start-ADSetup
