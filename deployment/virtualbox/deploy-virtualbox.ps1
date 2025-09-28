# Red Team Lab - VirtualBox Deployment Script (PowerShell)
# This script automates the deployment of the lab environment on VirtualBox

param(
    [string]$LabDir = "C:\RedTeamLab",
    [string]$VBoxDir = "$env:USERPROFILE\VirtualBox VMs\RedTeamLab",
    [switch]$SkipDownloads,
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

# Check if VirtualBox is installed
function Test-VirtualBoxInstallation {
    Write-Info "Checking VirtualBox installation..."
    try {
        $null = Get-Command VBoxManage -ErrorAction Stop
        Write-Success "VirtualBox is installed"
        return $true
    }
    catch {
        Write-Error "VirtualBox is not installed. Please install VirtualBox first."
        Write-Info "Download from: https://www.virtualbox.org/wiki/Downloads"
        return $false
    }
}

# Create directory structure
function New-DirectoryStructure {
    Write-Info "Creating directory structure..."
    
    $directories = @(
        "$LabDir\isos",
        "$LabDir\networks", 
        "$LabDir\scripts",
        "$LabDir\configs",
        "$LabDir\logs"
    )
    
    foreach ($dir in $directories) {
        if (!(Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
        }
    }
    
    if (!(Test-Path $VBoxDir)) {
        New-Item -ItemType Directory -Path $VBoxDir -Force | Out-Null
    }
    
    Write-Success "Directory structure created"
}

# Download required ISOs
function Get-RequiredISOs {
    if ($SkipDownloads) {
        Write-Warning "Skipping ISO downloads"
        return
    }
    
    Write-Info "Checking for required ISOs..."
    
    $isos = @{
        "kali-linux.iso" = "https://cdimage.kali.org/kali-2023.4/kali-linux-2023.4-installer-amd64.iso"
        "ubuntu-22.04.iso" = "https://releases.ubuntu.com/22.04/ubuntu-22.04.3-desktop-amd64.iso"
    }
    
    foreach ($iso in $isos.GetEnumerator()) {
        $isoPath = "$LabDir\isos\$($iso.Key)"
        
        if (!(Test-Path $isoPath)) {
            Write-Info "Downloading $($iso.Key)..."
            try {
                Invoke-WebRequest -Uri $iso.Value -OutFile $isoPath -UseBasicParsing
                Write-Success "Downloaded $($iso.Key)"
            }
            catch {
                Write-Warning "Failed to download $($iso.Key): $($_.Exception.Message)"
            }
        }
        else {
            Write-Success "$($iso.Key) already exists"
        }
    }
    
    # Check for Windows ISOs
    $windowsIsos = @("windows-server-2022.iso", "windows-10.iso")
    foreach ($iso in $windowsIsos) {
        $isoPath = "$LabDir\isos\$iso"
        if (!(Test-Path $isoPath)) {
            Write-Warning "$iso not found. Please download and place it in $LabDir\isos"
            switch ($iso) {
                "windows-server-2022.iso" { 
                    Write-Info "Download URL: https://www.microsoft.com/en-us/evalcenter/evaluate-windows-server-2022"
                }
                "windows-10.iso" { 
                    Write-Info "Download URL: https://www.microsoft.com/en-us/software-download/windows10ISO"
                }
            }
        }
    }
}

# Create VirtualBox networks
function New-VirtualBoxNetworks {
    Write-Info "Creating VirtualBox networks..."
    
    $networks = @(
        @{ Name = "vboxnet0"; IP = "192.168.1.1"; Netmask = "255.255.255.0"; Description = "DMZ Network" },
        @{ Name = "vboxnet1"; IP = "192.168.100.1"; Netmask = "255.255.255.0"; Description = "Internal Network" },
        @{ Name = "vboxnet2"; IP = "192.168.200.1"; Netmask = "255.255.255.0"; Description = "Management Network" }
    )
    
    foreach ($network in $networks) {
        try {
            # Create host-only interface
            & VBoxManage hostonlyif create | Out-Null
            
            # Configure IP
            & VBoxManage hostonlyif ipconfig $network.Name --ip $network.IP --netmask $network.Netmask | Out-Null
            
            Write-Success "Created $($network.Description) ($($network.Name))"
        }
        catch {
            Write-Warning "Network $($network.Name) may already exist"
        }
    }
}

# Create VM function
function New-VirtualMachine {
    param(
        [string]$Name,
        [string]$OSType,
        [int]$Memory,
        [int]$CPUs,
        [int]$DiskSize,
        [string]$ISOFile,
        [string]$NetworkAdapter,
        [string]$MACAddress
    )
    
    Write-Info "Creating VM: $Name"
    
    $vmPath = "$VBoxDir\$Name"
    
    try {
        # Create VM
        & VBoxManage createvm --name $Name --ostype $OSType --register --basefolder $VBoxDir | Out-Null
        
        # Configure VM settings
        & VBoxManage modifyvm $Name --memory $Memory --cpus $CPUs --vram 128 | Out-Null
        & VBoxManage modifyvm $Name --nic1 hostonly --hostonlyadapter1 $NetworkAdapter | Out-Null
        & VBoxManage modifyvm $Name --macaddress1 $MACAddress | Out-Null
        
        # Create and attach storage
        & VBoxManage createhd --filename "$vmPath\$Name.vdi" --size $DiskSize | Out-Null
        & VBoxManage storagectl $Name --name "SATA Controller" --add sata --controller IntelAhci | Out-Null
        & VBoxManage storageattach $Name --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$vmPath\$Name.vdi" | Out-Null
        
        # Attach ISO if provided
        if ($ISOFile -and (Test-Path $ISOFile)) {
            & VBoxManage storageattach $Name --storagectl "SATA Controller" --port 1 --device 0 --type dvddrive --medium $ISOFile | Out-Null
        }
        
        Write-Success "VM $Name created successfully"
    }
    catch {
        Write-Error "Failed to create VM $Name`: $($_.Exception.Message)"
    }
}

# Create all VMs
function New-AllVirtualMachines {
    Write-Info "Creating virtual machines..."
    
    # Domain Controller
    $dcISO = "$LabDir\isos\windows-server-2022.iso"
    New-VirtualMachine -Name "DC-01" -OSType "Windows2022_64" -Memory 4096 -CPUs 2 -DiskSize 80000 -ISOFile $dcISO -NetworkAdapter "vboxnet1" -MACAddress "080027000001"
    
    # Workstation
    $wsISO = "$LabDir\isos\windows-10.iso"
    New-VirtualMachine -Name "WS-01" -OSType "Windows10_64" -Memory 4096 -CPUs 2 -DiskSize 60000 -ISOFile $wsISO -NetworkAdapter "vboxnet1" -MACAddress "080027000002"
    
    # Web Server
    $webISO = "$LabDir\isos\ubuntu-22.04.iso"
    New-VirtualMachine -Name "WEB-01" -OSType "Ubuntu_64" -Memory 2048 -CPUs 2 -DiskSize 40000 -ISOFile $webISO -NetworkAdapter "vboxnet0" -MACAddress "080027000003"
    
    # Attacker Machine
    $attISO = "$LabDir\isos\kali-linux.iso"
    New-VirtualMachine -Name "ATT-01" -OSType "Debian_64" -Memory 8192 -CPUs 4 -DiskSize 100000 -ISOFile $attISO -NetworkAdapter "vboxnet1" -MACAddress "080027000005"
    
    # Add second network adapter to WEB-01
    & VBoxManage modifyvm "WEB-01" --nic2 hostonly --hostonlyadapter2 "vboxnet1" | Out-Null
    & VBoxManage modifyvm "WEB-01" --macaddress2 "080027000004" | Out-Null
}

# Create VM snapshots
function New-VMSnapshots {
    Write-Info "Creating VM snapshots..."
    
    $vms = @("DC-01", "WS-01", "WEB-01", "ATT-01")
    
    foreach ($vm in $vms) {
        try {
            & VBoxManage snapshot $vm take "Initial State" --description "Clean installation state" | Out-Null
            Write-Success "Snapshot created for $vm"
        }
        catch {
            Write-Warning "Failed to create snapshot for $vm`: $($_.Exception.Message)"
        }
    }
}

# Generate deployment report
function New-DeploymentReport {
    Write-Info "Generating deployment report..."
    
    $reportFile = "$LabDir\deployment-report.txt"
    
    $report = @"
Red Team Lab Deployment Report
==============================
Deployment Date: $(Get-Date)
Deployment Method: VirtualBox (PowerShell)

Virtual Machines Created:
------------------------
$(VBoxManage list vms)

Network Configuration:
--------------------
$(VBoxManage list hostonlyifs)

VM Details:
----------
"@
    
    $vms = @("DC-01", "WS-01", "WEB-01", "ATT-01")
    foreach ($vm in $vms) {
        $report += "`n=== $vm ===`n"
        $vmInfo = & VBoxManage showvminfo $vm --machinereadable | Select-String -Pattern "^(name|memory|cpus|nic1|macaddress1)"
        $report += $vmInfo -join "`n"
    }
    
    $report += @"

Next Steps:
----------
1. Start each VM and complete OS installation
2. Configure Active Directory on DC-01
3. Join WS-01 to the domain
4. Install web applications on WEB-01
5. Install red team tools on ATT-01
6. Run lab validation scripts

Lab Configuration Files:
-----------------------
Network Topology: lab-architecture/network-topology.yaml
Domain Config: configs/active-directory-setup.ps1
Web App Setup: scripts/web-app-setup.sh
Red Team Tools: scripts/red-team-tools-setup.sh

"@
    
    $report | Out-File -FilePath $reportFile -Encoding UTF8
    Write-Success "Deployment report generated: $reportFile"
}

# Main deployment function
function Start-RedTeamLabDeployment {
    Write-Info "Starting Red Team Lab deployment on VirtualBox..."
    
    if (!(Test-VirtualBoxInstallation)) {
        return
    }
    
    New-DirectoryStructure
    Get-RequiredISOs
    New-VirtualBoxNetworks
    New-AllVirtualMachines
    New-VMSnapshots
    New-DeploymentReport
    
    Write-Success "Red Team Lab deployment completed successfully!"
    Write-Info "Please refer to the deployment report for next steps."
    Write-Info "Report location: $LabDir\deployment-report.txt"
}

# Run deployment
Start-RedTeamLabDeployment
