#!/bin/bash
# Cursor DNS Diagnostic Script
# Run this on your macOS machine to diagnose the DNS issue

echo "=== Cursor DNS Diagnostic ==="
echo ""

# Check DNS servers
echo "1. Current DNS Configuration:"
scutil --dns | grep -A 3 "nameserver\[0\]" | head -5
echo ""

# Check network interfaces
echo "2. Network Interfaces:"
ifconfig | grep -E "^[a-z]|inet " | head -20
echo ""

# Test DNS resolution with different methods
echo "3. Testing DNS Resolution:"
echo "   a) Using system resolver:"
getent hosts api2.cursor.sh 2>&1 | head -3 || echo "   ❌ Failed"
echo ""

echo "   b) Using nslookup:"
nslookup api2.cursor.sh 2>&1 | head -5 || echo "   ❌ Failed"
echo ""

echo "   c) Using dig:"
dig api2.cursor.sh +short 2>&1 | head -3 || echo "   ❌ Failed"
echo ""

# Check for VPN/filters
echo "4. Active VPN/Network Filters:"
scutil --nc list 2>/dev/null | grep Connected || echo "   No VPNs detected via scutil"
echo ""

# Check hosts file
echo "5. Checking /etc/hosts for cursor entries:"
grep -i cursor /etc/hosts 2>/dev/null || echo "   No cursor entries found"
echo ""

# Check for DNS filtering apps
echo "6. Checking for common DNS filtering processes:"
ps aux | grep -iE "(zscaler|cisco|warp|nextdns|pihole|little.snitch)" | grep -v grep || echo "   None detected"
echo ""

# Test connectivity to resolved IPs
echo "7. Testing connectivity to api2.cursor.sh IPs:"
IP=$(dig api2.cursor.sh +short | head -1)
if [ -n "$IP" ]; then
    echo "   Testing connection to $IP:"
    timeout 3 curl -s -o /dev/null -w "   HTTP Status: %{http_code}\n" https://$IP 2>&1 || echo "   ❌ Connection failed"
else
    echo "   ❌ Could not resolve IP"
fi
echo ""

echo "=== Diagnostic Complete ==="
