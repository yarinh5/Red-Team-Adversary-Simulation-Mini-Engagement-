#!/bin/bash

# Red Team Lab - VirtualBox Deployment Script
# This script automates the deployment of the lab environment on VirtualBox

set -e

# Configuration
LAB_DIR="/opt/redteam-lab"
VBOX_DIR="$HOME/VirtualBox VMs/RedTeamLab"
ISO_DIR="$LAB_DIR/isos"
NETWORK_DIR="$LAB_DIR/networks"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check if VirtualBox is installed
check_virtualbox() {
    log "Checking VirtualBox installation..."
    if ! command -v VBoxManage &> /dev/null; then
        error "VirtualBox is not installed. Please install VirtualBox first."
        exit 1
    fi
    success "VirtualBox is installed"
}

# Create directory structure
create_directories() {
    log "Creating directory structure..."
    mkdir -p "$LAB_DIR"/{isos,networks,scripts,configs}
    mkdir -p "$VBOX_DIR"
    success "Directory structure created"
}

# Download required ISOs
download_isos() {
    log "Checking for required ISOs..."
    
    # Windows Server 2022 ISO
    if [ ! -f "$ISO_DIR/windows-server-2022.iso" ]; then
        warning "Windows Server 2022 ISO not found. Please download and place it in $ISO_DIR"
        echo "Download URL: https://www.microsoft.com/en-us/evalcenter/evaluate-windows-server-2022"
    fi
    
    # Windows 10/11 ISO
    if [ ! -f "$ISO_DIR/windows-10.iso" ]; then
        warning "Windows 10 ISO not found. Please download and place it in $ISO_DIR"
        echo "Download URL: https://www.microsoft.com/en-us/software-download/windows10ISO"
    fi
    
    # Kali Linux ISO
    if [ ! -f "$ISO_DIR/kali-linux.iso" ]; then
        log "Downloading Kali Linux ISO..."
        wget -O "$ISO_DIR/kali-linux.iso" "https://cdimage.kali.org/kali-2023.4/kali-linux-2023.4-installer-amd64.iso"
    fi
    
    # Ubuntu 22.04 ISO
    if [ ! -f "$ISO_DIR/ubuntu-22.04.iso" ]; then
        log "Downloading Ubuntu 22.04 ISO..."
        wget -O "$ISO_DIR/ubuntu-22.04.iso" "https://releases.ubuntu.com/22.04/ubuntu-22.04.3-desktop-amd64.iso"
    fi
}

# Create VirtualBox networks
create_networks() {
    log "Creating VirtualBox networks..."
    
    # DMZ Network
    VBoxManage hostonlyif create || true
    VBoxManage hostonlyif ipconfig vboxnet0 --ip 192.168.1.1 --netmask 255.255.255.0
    
    # Internal Network
    VBoxManage hostonlyif create || true
    VBoxManage hostonlyif ipconfig vboxnet1 --ip 192.168.100.1 --netmask 255.255.255.0
    
    # Management Network
    VBoxManage hostonlyif create || true
    VBoxManage hostonlyif ipconfig vboxnet2 --ip 192.168.200.1 --netmask 255.255.255.0
    
    success "VirtualBox networks created"
}

# Create Domain Controller VM
create_dc_vm() {
    log "Creating Domain Controller VM..."
    
    VM_NAME="DC-01"
    VM_PATH="$VBOX_DIR/$VM_NAME"
    
    VBoxManage createvm --name "$VM_NAME" --ostype "Windows2022_64" --register --basefolder "$VBOX_DIR"
    VBoxManage modifyvm "$VM_NAME" --memory 4096 --cpus 2 --vram 128
    VBoxManage modifyvm "$VM_NAME" --nic1 hostonly --hostonlyadapter1 vboxnet1
    VBoxManage modifyvm "$VM_NAME" --macaddress1 080027000001
    VBoxManage createhd --filename "$VM_PATH/$VM_NAME.vdi" --size 80000
    VBoxManage storagectl "$VM_NAME" --name "SATA Controller" --add sata --controller IntelAhci
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$VM_PATH/$VM_NAME.vdi"
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 1 --device 0 --type dvddrive --medium "$ISO_DIR/windows-server-2022.iso"
    
    success "Domain Controller VM created"
}

# Create Workstation VM
create_ws_vm() {
    log "Creating Workstation VM..."
    
    VM_NAME="WS-01"
    VM_PATH="$VBOX_DIR/$VM_NAME"
    
    VBoxManage createvm --name "$VM_NAME" --ostype "Windows10_64" --register --basefolder "$VBOX_DIR"
    VBoxManage modifyvm "$VM_NAME" --memory 4096 --cpus 2 --vram 128
    VBoxManage modifyvm "$VM_NAME" --nic1 hostonly --hostonlyadapter1 vboxnet1
    VBoxManage modifyvm "$VM_NAME" --macaddress1 080027000002
    VBoxManage createhd --filename "$VM_PATH/$VM_NAME.vdi" --size 60000
    VBoxManage storagectl "$VM_NAME" --name "SATA Controller" --add sata --controller IntelAhci
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$VM_PATH/$VM_NAME.vdi"
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 1 --device 0 --type dvddrive --medium "$ISO_DIR/windows-10.iso"
    
    success "Workstation VM created"
}

# Create Web Server VM
create_web_vm() {
    log "Creating Web Server VM..."
    
    VM_NAME="WEB-01"
    VM_PATH="$VBOX_DIR/$VM_NAME"
    
    VBoxManage createvm --name "$VM_NAME" --ostype "Ubuntu_64" --register --basefolder "$VBOX_DIR"
    VBoxManage modifyvm "$VM_NAME" --memory 2048 --cpus 2 --vram 128
    VBoxManage modifyvm "$VM_NAME" --nic1 hostonly --hostonlyadapter1 vboxnet0
    VBoxManage modifyvm "$VM_NAME" --nic2 hostonly --hostonlyadapter2 vboxnet1
    VBoxManage modifyvm "$VM_NAME" --macaddress1 080027000003
    VBoxManage modifyvm "$VM_NAME" --macaddress2 080027000004
    VBoxManage createhd --filename "$VM_PATH/$VM_NAME.vdi" --size 40000
    VBoxManage storagectl "$VM_NAME" --name "SATA Controller" --add sata --controller IntelAhci
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$VM_PATH/$VM_NAME.vdi"
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 1 --device 0 --type dvddrive --medium "$ISO_DIR/ubuntu-22.04.iso"
    
    success "Web Server VM created"
}

# Create Attacker VM
create_attacker_vm() {
    log "Creating Attacker VM..."
    
    VM_NAME="ATT-01"
    VM_PATH="$VBOX_DIR/$VM_NAME"
    
    VBoxManage createvm --name "$VM_NAME" --ostype "Debian_64" --register --basefolder "$VBOX_DIR"
    VBoxManage modifyvm "$VM_NAME" --memory 8192 --cpus 4 --vram 128
    VBoxManage modifyvm "$VM_NAME" --nic1 hostonly --hostonlyadapter1 vboxnet1
    VBoxManage modifyvm "$VM_NAME" --macaddress1 080027000005
    VBoxManage createhd --filename "$VM_PATH/$VM_NAME.vdi" --size 100000
    VBoxManage storagectl "$VM_NAME" --name "SATA Controller" --add sata --controller IntelAhci
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$VM_PATH/$VM_NAME.vdi"
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 1 --device 0 --type dvddrive --medium "$ISO_DIR/kali-linux.iso"
    
    success "Attacker VM created"
}

# Create VM snapshots
create_snapshots() {
    log "Creating VM snapshots..."
    
    for vm in "DC-01" "WS-01" "WEB-01" "ATT-01"; do
        VBoxManage snapshot "$vm" take "Initial State" --description "Clean installation state"
        success "Snapshot created for $vm"
    done
}

# Generate deployment report
generate_report() {
    log "Generating deployment report..."
    
    REPORT_FILE="$LAB_DIR/deployment-report.txt"
    
    cat > "$REPORT_FILE" << EOF
Red Team Lab Deployment Report
==============================
Deployment Date: $(date)
Deployment Method: VirtualBox

Virtual Machines Created:
------------------------
$(VBoxManage list vms)

Network Configuration:
--------------------
$(VBoxManage list hostonlyifs)

VM Details:
----------
$(for vm in "DC-01" "WS-01" "WEB-01" "ATT-01"; do
    echo "=== $vm ==="
    VBoxManage showvminfo "$vm" --machinereadable | grep -E "^(name|memory|cpus|nic1|macaddress1)"
    echo
done)

Next Steps:
----------
1. Start each VM and complete OS installation
2. Configure Active Directory on DC-01
3. Join WS-01 to the domain
4. Install web applications on WEB-01
5. Install red team tools on ATT-01
6. Run lab validation scripts

EOF
    
    success "Deployment report generated: $REPORT_FILE"
}

# Main deployment function
main() {
    log "Starting Red Team Lab deployment on VirtualBox..."
    
    check_virtualbox
    create_directories
    download_isos
    create_networks
    create_dc_vm
    create_ws_vm
    create_web_vm
    create_attacker_vm
    create_snapshots
    generate_report
    
    success "Red Team Lab deployment completed successfully!"
    log "Please refer to the deployment report for next steps."
}

# Run main function
main "$@"
