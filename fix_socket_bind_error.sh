#!/bin/bash
# Fix for "isc_socket_bind: address not available" on macOS
# This error prevents nslookup/dig from working, blocking Cursor

set -e

echo "=== Fixing Socket Bind Error ==="
echo ""
echo "This script addresses the 'isc_socket_bind: address not available' error"
echo "that prevents DNS resolution on macOS."
echo ""

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "❌ This script is for macOS only"
    exit 1
fi

# Step 1: Check network interfaces
echo "Step 1: Checking network interfaces..."
INTERFACES=$(ifconfig | grep "^[a-z]" | awk '{print $1}' | sed 's/:$//')
echo "Found interfaces: $INTERFACES"
echo ""

# Check if loopback is up
if ! ifconfig lo0 | grep -q "inet "; then
    echo "⚠ Loopback interface (lo0) may not be properly configured"
    echo "   Attempting to bring it up..."
    sudo ifconfig lo0 up || echo "   Could not bring up lo0"
fi

# Step 2: Check for VPN/Filter processes
echo "Step 2: Checking for VPN/Filter processes..."
VPN_PROCESSES=$(ps aux | grep -iE "(zscaler|cisco|warp|nextdns|pihole|little.snitch|vpn)" | grep -v grep || true)
if [ -n "$VPN_PROCESSES" ]; then
    echo "⚠ Found potential VPN/Filter processes:"
    echo "$VPN_PROCESSES" | head -5
    echo ""
    echo "Please disconnect VPN/filters and try again."
    echo ""
else
    echo "✓ No VPN/Filter processes detected"
fi
echo ""

# Step 3: Check DNS resolver configuration
echo "Step 3: Checking DNS resolver configuration..."
RESOLVER_FILES=$(ls /etc/resolver/* 2>/dev/null || echo "")
if [ -n "$RESOLVER_FILES" ]; then
    echo "⚠ Found custom resolver files:"
    echo "$RESOLVER_FILES"
    echo ""
    echo "These may be causing issues. Review them:"
    for file in $RESOLVER_FILES; do
        echo "  $file:"
        cat "$file" | sed 's/^/    /'
    done
    echo ""
fi

# Step 4: Check environment variables
echo "Step 4: Checking environment variables..."
if [ -n "$RES_OPTIONS" ]; then
    echo "⚠ RES_OPTIONS is set: $RES_OPTIONS"
    echo "   This may interfere with DNS resolution"
fi
if [ -n "$BIND_INTERFACE" ]; then
    echo "⚠ BIND_INTERFACE is set: $BIND_INTERFACE"
    echo "   This may cause socket bind errors"
fi
echo ""

# Step 5: Reset network settings
echo "Step 5: Resetting network settings..."
echo "   Flushing DNS cache..."
sudo dscacheutil -flushcache
sudo killall -HUP mDNSResponder
echo "   ✓ DNS cache flushed"
echo ""

# Step 6: Set public DNS
echo "Step 6: Setting public DNS servers..."
ACTIVE_INTERFACE=$(networksetup -listallnetworkservices | grep -E "Wi-Fi|Ethernet|USB" | head -1)
if [ -z "$ACTIVE_INTERFACE" ]; then
    echo "⚠ Could not detect active network interface"
    echo "   Please set DNS manually:"
    echo "   System Settings → Network → Wi-Fi → Details → DNS"
    echo "   Add: 8.8.8.8 and 1.1.1.1"
else
    echo "   Using interface: $ACTIVE_INTERFACE"
    sudo networksetup -setdnsservers "$ACTIVE_INTERFACE" 8.8.8.8 1.1.1.1
    echo "   ✓ DNS servers set to 8.8.8.8, 1.1.1.1"
fi
echo ""

# Step 7: Test resolution
echo "Step 7: Testing DNS resolution..."
sleep 2

# Try getent first (uses system resolver, not nslookup)
if getent hosts api2.cursor.sh > /dev/null 2>&1; then
    echo "✓ DNS resolution working via system resolver!"
    echo ""
    echo "Resolved IPs:"
    getent hosts api2.cursor.sh | awk '{print $1}'
    echo ""
    echo "✅ Fix successful! Cursor should now be able to connect."
    echo ""
    echo "Note: nslookup/dig may still show errors due to socket binding,"
    echo "but the system resolver (used by Cursor) is working."
elif nslookup api2.cursor.sh > /dev/null 2>&1; then
    echo "✓ DNS resolution working!"
    echo ""
    echo "Resolved IPs:"
    nslookup api2.cursor.sh | grep "Address:" | tail -n +2
    echo ""
    echo "✅ Fix successful! Cursor should now be able to connect."
else
    echo "❌ DNS resolution still failing"
    echo ""
    echo "Additional troubleshooting steps:"
    echo ""
    echo "1. Restart your Mac (clears network stack issues)"
    echo ""
    echo "2. Check System Settings → Network → Firewall"
    echo "   Ensure it's not blocking DNS queries"
    echo ""
    echo "3. Try resetting network location:"
    echo "   System Settings → Network → Location → Edit Locations"
    echo "   Create a new location and test"
    echo ""
    echo "4. Check for Little Snitch or similar firewall apps"
    echo "   Temporarily disable and test"
    echo ""
    echo "5. If on corporate network, contact IT to whitelist:"
    echo "   - api2.cursor.sh"
    echo "   - api2geo.cursor.sh"
    echo "   - api2direct.cursor.sh"
fi

echo ""
echo "=== Script Complete ==="
