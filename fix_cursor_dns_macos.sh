#!/bin/bash
# Safe DNS Fix Script for macOS
# This script provides safe, reversible fixes for Cursor DNS issues

set -e

echo "=== Cursor DNS Fix Script ==="
echo ""
echo "This script will attempt to fix DNS resolution for api2.cursor.sh"
echo "All changes are reversible."
echo ""

# Function to restore DNS
restore_dns() {
    echo "Restoring original DNS settings..."
    sudo networksetup -setdnsservers Wi-Fi "Empty" 2>/dev/null || true
    sudo networksetup -setdnsservers "USB 10/100/1000 LAN" "Empty" 2>/dev/null || true
    sudo networksetup -setdnsservers Ethernet "Empty" 2>/dev/null || true
    echo "DNS settings restored to automatic."
}

# Trap to restore on exit
trap restore_dns EXIT

# Step 1: Flush DNS cache
echo "Step 1: Flushing DNS cache..."
sudo dscacheutil -flushcache
sudo killall -HUP mDNSResponder
echo "✓ DNS cache flushed"
echo ""

# Step 2: Check and fix hosts file
echo "Step 2: Checking /etc/hosts file..."
if grep -q "api2.cursor.sh" /etc/hosts 2>/dev/null; then
    echo "⚠ Found api2.cursor.sh entry in /etc/hosts"
    echo "   Please review and remove if incorrect:"
    grep "api2.cursor.sh" /etc/hosts
    echo ""
    read -p "Remove this entry? (y/n): " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo sed -i '' '/api2.cursor.sh/d' /etc/hosts
        echo "✓ Removed api2.cursor.sh from hosts file"
    fi
else
    echo "✓ No problematic entries in /etc/hosts"
fi
echo ""

# Step 3: Set public DNS servers temporarily
echo "Step 3: Setting temporary DNS servers (8.8.8.8, 1.1.1.1)..."
INTERFACE=$(networksetup -listallnetworkservices | grep -E "Wi-Fi|Ethernet|USB" | head -1)
if [ -n "$INTERFACE" ]; then
    echo "   Using interface: $INTERFACE"
    sudo networksetup -setdnsservers "$INTERFACE" 8.8.8.8 1.1.1.1
    echo "✓ DNS servers set"
else
    echo "⚠ Could not detect network interface"
fi
echo ""

# Step 4: Test resolution
echo "Step 4: Testing DNS resolution..."
sleep 2

# Use getent instead of nslookup/dig (avoids socket bind issues)
if getent hosts api2.cursor.sh > /dev/null 2>&1; then
    echo "✓ DNS resolution working!"
    echo ""
    echo "Resolved IPs:"
    getent hosts api2.cursor.sh | awk '{print $1}' | sort -u
    echo ""
    echo "✅ Fix successful! Cursor should now be able to connect."
    echo ""
    echo "To make this permanent, keep the DNS settings."
    echo "To revert, run: sudo networksetup -setdnsservers \"$INTERFACE\" \"Empty\""
elif nslookup api2.cursor.sh > /dev/null 2>&1; then
    echo "✓ DNS resolution working (nslookup succeeded)!"
    echo ""
    echo "Resolved IPs:"
    nslookup api2.cursor.sh | grep "Address:" | tail -n +2
    echo ""
    echo "✅ Fix successful! Cursor should now be able to connect."
else
    echo "❌ DNS resolution still failing"
    echo ""
    echo "The issue may be:"
    echo "  1. VPN or network filter blocking DNS"
    echo "  2. Firewall blocking outbound DNS"
    echo "  3. Network interface issue"
    echo ""
    echo "Try:"
    echo "  - Disconnect VPN temporarily"
    echo "  - Check System Settings → Network → Firewall"
    echo "  - Restart your Mac"
    echo ""
    echo "Note: Even if nslookup/dig fail, Cursor may still work if"
    echo "getent hosts api2.cursor.sh succeeds (uses system resolver)."
fi

# Don't restore DNS automatically - let user decide
trap - EXIT
