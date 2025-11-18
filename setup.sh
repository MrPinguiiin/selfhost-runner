#!/bin/bash
# Setup script untuk GitHub Actions Self-Hosted Runner di VPS
# Run dengan: sudo bash setup-runner-vps.sh

set -e

echo "🚀 Starting VPS setup for GitHub Actions Runner..."

# Colors untuk output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Please run as root (use sudo)${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Running as root${NC}"

# ============================================
# 1. Detect runner user dan setup Docker permissions
# ============================================
echo ""
echo -e "${YELLOW}📦 Detecting GitHub Actions runner user...${NC}"

# Cari user yang menjalankan runner service
RUNNER_USER=""

# Method 1: Cek dari running service
if systemctl list-units --full -all | grep -q 'actions.runner'; then
    RUNNER_SERVICE=$(systemctl list-units --full -all | grep 'actions.runner' | awk '{print $1}' | head -1)
    RUNNER_USER=$(systemctl show -p User "$RUNNER_SERVICE" | cut -d'=' -f2)
    echo -e "${GREEN}✅ Found runner service: $RUNNER_SERVICE${NC}"
    echo -e "${GREEN}✅ Runner user: $RUNNER_USER${NC}"
fi

# Method 2: Fallback - cari folder actions-runner di semua home directories
if [ -z "$RUNNER_USER" ]; then
    echo -e "${YELLOW}Searching for actions-runner in home directories...${NC}"
    RUNNER_DIR=$(find /home -maxdepth 2 -type d -name "actions-runner" 2>/dev/null | head -1)
    
    if [ -n "$RUNNER_DIR" ]; then
        # Extract username dari path /home/USERNAME/actions-runner
        RUNNER_USER=$(echo "$RUNNER_DIR" | cut -d'/' -f3)
        echo -e "${GREEN}✅ Found actions-runner at: $RUNNER_DIR${NC}"
        echo -e "${GREEN}✅ Detected runner user: $RUNNER_USER${NC}"
    fi
fi

# Method 3: Check root directory
if [ -z "$RUNNER_USER" ] && [ -d "/root/actions-runner" ]; then
    RUNNER_USER="root"
    echo -e "${GREEN}✅ Found actions-runner at: /root/actions-runner${NC}"
    echo -e "${GREEN}✅ Runner user: $RUNNER_USER${NC}"
fi

# Jika masih belum ketemu
if [ -z "$RUNNER_USER" ]; then
    echo -e "${RED}❌ GitHub Actions runner not found!${NC}"
    echo -e "${YELLOW}ℹ️  Please install GitHub Actions runner first${NC}"
    echo ""
    echo -e "${YELLOW}Checked locations:${NC}"
    echo "  - systemctl services (actions.runner.*)"
    echo "  - /home/*/actions-runner"
    echo "  - /root/actions-runner"
    exit 1
fi

# Add runner user ke docker group
echo ""
echo -e "${YELLOW}📦 Setting up Docker permissions for user: $RUNNER_USER...${NC}"

# Check if docker group exists
if ! getent group docker >/dev/null; then
    echo -e "${YELLOW}⚠️  Docker group not found, checking Docker installation...${NC}"
    
    # Check if docker is installed
    if ! command -v docker &> /dev/null; then
        echo -e "${RED}❌ Docker is not installed!${NC}"
        echo -e "${YELLOW}📥 Installing Docker...${NC}"
        
        # Install Docker
        curl -fsSL https://get.docker.com -o get-docker.sh
        sh get-docker.sh
        rm get-docker.sh
        
        echo -e "${GREEN}✅ Docker installed successfully${NC}"
    else
        echo -e "${YELLOW}⚠️  Docker is installed but group doesn't exist, creating docker group...${NC}"
        groupadd docker
    fi
fi

usermod -aG docker "$RUNNER_USER"
echo -e "${GREEN}✅ Added '$RUNNER_USER' to docker group${NC}"

# ============================================
# 2. Setup 5GB Swap
# ============================================
echo ""
echo -e "${YELLOW}💾 Setting up 5GB swap...${NC}"

# Check if swap already exists
EXISTING_SWAP=$(swapon --show | grep -v NAME | wc -l)

if [ "$EXISTING_SWAP" -gt 0 ]; then
    echo -e "${YELLOW}⚠️  Swap already exists, removing old swap...${NC}"
    swapoff -a
    sed -i '/swap/d' /etc/fstab
    rm -f /swapfile
fi

# Create 5GB swap file
echo -e "${YELLOW}📝 Creating 5GB swap file...${NC}"
fallocate -l 5G /swapfile

# Set correct permissions
chmod 600 /swapfile
echo -e "${GREEN}✅ Set swap file permissions${NC}"

# Make swap
mkswap /swapfile
echo -e "${GREEN}✅ Created swap filesystem${NC}"

# Enable swap
swapon /swapfile
echo -e "${GREEN}✅ Enabled swap${NC}"

# Make swap permanent
if ! grep -q '/swapfile' /etc/fstab; then
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
    echo -e "${GREEN}✅ Added swap to /etc/fstab${NC}"
fi

# Configure swappiness (recommended: 10 for servers)
sysctl vm.swappiness=10
if ! grep -q 'vm.swappiness' /etc/sysctl.conf; then
    echo 'vm.swappiness=10' >> /etc/sysctl.conf
    echo -e "${GREEN}✅ Set swappiness to 10${NC}"
fi

# ============================================
# 3. Verify setup
# ============================================
echo ""
echo -e "${GREEN}🔍 Verifying setup...${NC}"
echo ""

# Check Docker group
echo -e "${YELLOW}Docker groups for $RUNNER_USER user:${NC}"
groups "$RUNNER_USER"

# Check swap
echo ""
echo -e "${YELLOW}Swap status:${NC}"
swapon --show
free -h

# ============================================
# 4. Restart runner service
# ============================================
echo ""
echo -e "${YELLOW}🔄 Restarting GitHub Actions runner service...${NC}"

# Check if runner service exists
if systemctl list-units --full -all | grep -q 'actions.runner'; then
    RUNNER_SERVICE=$(systemctl list-units --full -all | grep 'actions.runner' | awk '{print $1}' | head -1)
    systemctl restart "$RUNNER_SERVICE"
    echo -e "${GREEN}✅ Restarted runner service: $RUNNER_SERVICE${NC}"
else
    echo -e "${YELLOW}⚠️  Runner service not found, skipping restart${NC}"
    echo -e "${YELLOW}ℹ️  You may need to restart manually or reboot the server${NC}"
fi

# ============================================
# 5. Summary
# ============================================
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}✅ VPS Setup Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Summary:${NC}"
echo "  - User '$RUNNER_USER' added to docker group"
echo "  - 5GB swap created and enabled"
echo "  - Swappiness set to 10"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "  1. Test runner: su - $RUNNER_USER -c 'docker ps'"
echo "  2. Reboot if runner service wasn't restarted: sudo reboot"
echo "  3. Verify in GitHub: Settings > Actions > Runners"
echo ""
echo -e "${GREEN}🎉 Ready to run builds!${NC}"
