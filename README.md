# Red Team Adversary Simulation Lab

## Overview
A comprehensive lab environment for red team training and adversary simulation, featuring realistic attack scenarios mapped to the MITRE ATT&CK framework.

## Lab Architecture

### Virtual Machines
- **Domain Controller (DC-01)**: Windows Server 2022 with Active Directory
- **Workstation (WS-01)**: Windows 10/11 with domain-joined user accounts
- **Web Server (WEB-01)**: Linux/Windows with vulnerable web applications
- **Attacker Machine (ATT-01)**: Kali Linux with red team tools

### Network Topology
```
Internet Gateway (192.168.1.1)
    |
    ├── DMZ Network (192.168.1.0/24)
    │   ├── WEB-01 (192.168.1.10)
    │   └── Firewall/Proxy
    │
    ├── Internal Network (192.168.100.0/24)
    │   ├── DC-01 (192.168.100.10)
    │   ├── WS-01 (192.168.100.20)
    │   └── ATT-01 (192.168.100.100)
    │
    └── Management Network (192.168.200.0/24)
        └── Monitoring/Logging systems
```

## Attack Scenarios

### 1. Phishing Simulation
- **Tools**: Evilginx, Gophish
- **Techniques**: T1566 (Phishing), T1059 (Command and Scripting Interpreter)
- **Target**: Web applications, Office 365, VPN portals

### 2. Lateral Movement
- **Tools**: Mimikatz, CrackMapExec, BloodHound
- **Techniques**: T1550 (Use Alternate Authentication Material), T1482 (Domain Trust Discovery)
- **Methods**: Pass-the-Hash, Pass-the-Ticket, Kerberoasting

### 3. Privilege Escalation
- **Windows**: Token manipulation, UAC bypass, service exploitation
- **Linux**: SUID binaries, sudo misconfigurations, kernel exploits
- **Techniques**: T1055 (Process Injection), T1548 (Abuse Elevation Control Mechanism)

## Red Team Tools

### Command & Control (C2)
- **Cobalt Strike** (demo version)
- **Sliver** (open-source C2)
- **Metasploit Framework**

### Reconnaissance
- **BloodHound** (Active Directory mapping)
- **PowerView** (PowerShell AD enumeration)
- **Recon-ng** (OSINT gathering)

### Credential Access
- **Mimikatz** (credential dumping)
- **Hashcat** (password cracking)
- **John the Ripper**

## Deployment Options

### VirtualBox
```bash
./deploy-virtualbox.sh
```

### Proxmox
```bash
./deploy-proxmox.sh
```

### AWS
```bash
./deploy-aws.sh
```

## Documentation
- [Kill Chain Analysis](docs/kill-chain.md)
- [MITRE ATT&CK Mapping](docs/mitre-mapping.md)
- [Lab Setup Guide](docs/setup-guide.md)
- [Attack Scenarios](docs/attack-scenarios.md)

## Legal Notice
This lab is for educational and authorized testing purposes only. Ensure you have proper authorization before conducting any security testing activities.
