# 🛠️ Microsoft Office Installation Tool

An interactive command-line tool built on the **Office Deployment Tool (ODT)** for installing and removing
Microsoft Office versions through a simple menu-driven interface.

---

## ✨ Features

- 📦 Install **Office 365 / 2024 / 2021 / 2019 / 2016**
- 🌐 Three installation modes:
  - **Online Installation** — download and install directly
  - **Download Offline Files** — download only
  - **Offline Installation** — install from previously downloaded files
- 🌍 Language support: `ar-sa`, `en-us`, `fr-fr`, `Match OS`
- 🎯 Fine-grained component selection: Word, Excel, PowerPoint, Outlook, OneNote, Publisher, Access, Visio, Project, Proofing Tools, Teams, OneDrive
- 🗑️ **Selective uninstall** of installed Office products while keeping the rest
- 🔒 Disables Microsoft Office Telemetry after installation
- 🔑 Optional Office activation via MAS

---

## 📋 Requirements

| Requirement | Details |
|-------------|---------|
| **Operating System** | Windows 10 / 11 |
| **Privileges** | Administrator (required) |
| **Disk Space** | Depends on version and components (approx. 2–6 GB) |
| **Internet** | Required for Online Installation or Download mode |

---

## 🚀 Usage

1. TURN OFF your antivirus protections (e.g. Windows Defender...)
2. Clone the repository:
```cmd
git clone https://github.com/abderrahmane-707/MicrosoftOfficeInstallationTool.git
```
3. Right-click `office.bat` and choose **Run as administrator**.
4. Select the desired components from the menu, then press `S` to start.

---

## ⌨️ Menu Keys

| Key | Function |
|-----|----------|
| `1` – `12` | Toggle a specific component on/off |
| `A` | Select all |
| `D` | Deselect all |
| `U` | Toggle between Install / Uninstall |
| `V` | Toggle Office version |
| `L` | Toggle language |
| `M` | Toggle installation mode |
| `S` | Start the operation |
| `0` | Exit |

---
