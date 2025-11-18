# GitHub Actions Self-Hosted Runner Setup for VPS

Automated script to set up GitHub Actions Self-Hosted Runner on VPS with Docker support and swap memory.

## 🚀 Quick Start

### Run the Script

Copy and paste the command below into your terminal and press Enter.

```bash
wget -qO setup.sh https://raw.githubusercontent.com/MrPinguiiin/dockersetup/main/setup.sh && chmod +x setup.sh && sudo ./setup.sh
```

**IMPORTANT**: Make sure you have reviewed the script's contents before running it with root privileges.

## 📋 Prerequisites

Before running this script, ensure:

1. **GitHub Actions Runner is already installed** on your VPS
2. **VPS with Ubuntu/Debian** (or other compatible Linux distro)
3. **Root/sudo access** to run the script
4. **Internet connection** to download Docker if not already installed

## 🔧 What This Script Does

This script will perform automatic setup for:

### 1. Docker Setup
- ✅ Detect the user running GitHub Actions runner
- ✅ Add user to `docker` group
- ✅ Install Docker if not already installed
- ✅ Restart service if needed

### 2. Swap Memory Setup
- ✅ Create 5GB swap file
- ✅ Set swappiness to 10 (optimal for servers)
- ✅ Make swap permanent in `/etc/fstab`

### 3. Verification
- ✅ Verify Docker permissions
- ✅ Check swap status
- ✅ Restart GitHub Actions runner service

## 📖 Detailed Usage

### Manual Steps (Alternative)

If you want to run the script manually:

1. Download script:
   ```bash
   wget https://raw.githubusercontent.com/MrPinguiiin/dockersetup/main/setup.sh
   ```

2. Give execute permission:
   ```bash
   chmod +x setup.sh
   ```

3. Run with sudo:
   ```bash
   sudo ./setup.sh
   ```

### Verify Setup

After the script completes, verify with:

```bash
# Check Docker access
su - [runner-user] -c 'docker ps'

# Check swap
free -h
swapon --show

# Check runner service
sudo systemctl status actions.runner.*
```

## 🐛 Troubleshooting

### Script cannot find GitHub Actions runner
- Make sure GitHub Actions runner is installed and running
- Script searches in:
  - Systemd services: `actions.runner.*`
  - Home directories: `/home/*/actions-runner`
  - Root directory: `/root/actions-runner`

### Docker permission denied
- Restart VPS/server after script completes
- Or run: `newgrp docker`

### Swap not active
- Check with: `swapon --show`
- If empty, run: `sudo swapon /swapfile`

## 📁 Project Structure

```
├── setup.sh          # Main setup script
└── README.md         # This file
```

## 🤝 Contributing

Contributions welcome! Please create an issue or pull request.

## 📄 License

MIT License - feel free to use and modify.

## ⚠️ Disclaimer

Use this script at your own risk. Always review the code before running with root privileges.

---

**Happy coding! 🚀**
