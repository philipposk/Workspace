# Fixing Cursor DNS Issues on macOS

## Quick Fix (Safest)

Since `nslookup` and `dig` are failing with `isc_socket_bind: address not available`, this indicates a local networking issue, not a Cursor server problem.

### Option 1: Reset Network Settings (Recommended)

1. **Disconnect any VPN** temporarily
2. **Flush DNS cache:**
   ```bash
   sudo dscacheutil -flushcache
   sudo killall -HUP mDNSResponder
   ```
3. **Set public DNS servers:**
   ```bash
   # Find your active interface
   networksetup -listallnetworkservices
   
   # Set DNS (replace "Wi-Fi" with your interface name)
   sudo networksetup -setdnsservers Wi-Fi 8.8.8.8 1.1.1.1
   ```
4. **Test:**
   ```bash
   nslookup api2.cursor.sh
   ```

### Option 2: Check for Blocking Software

The `isc_socket_bind: address not available` error often comes from:
- **VPN clients** (Cisco AnyConnect, Zscaler, etc.)
- **DNS filtering apps** (NextDNS, Pi-hole, Little Snitch)
- **Corporate security software**

**To check:**
```bash
# List active VPNs
scutil --nc list

# Check for filtering processes
ps aux | grep -iE "(zscaler|cisco|warp|nextdns)"
```

**To fix:** Temporarily disconnect VPN/filters and test Cursor.

### Option 3: Network Interface Reset

If interfaces aren't properly bound:

1. **Toggle Wi-Fi:**
   - System Settings → Wi-Fi → Turn off
   - Wait 10 seconds
   - Turn back on

2. **Or restart networking:**
   ```bash
   sudo ifconfig en0 down
   sudo ifconfig en0 up
   ```
   (Replace `en0` with your interface from `ifconfig`)

### Option 4: Hosts File Workaround (Temporary)

As a last resort, add a hosts entry:

```bash
# Get a working IP from Google DNS
# Visit: https://dns.google/resolve?name=api2.cursor.sh&type=A

# Add to hosts file (replace IP with current one)
echo "54.81.35.56 api2.cursor.sh" | sudo tee -a /etc/hosts

# Flush DNS
sudo dscacheutil -flushcache
```

**⚠️ Warning:** IPs can change, so this may break later. Remove the entry once DNS is fixed.

## Diagnostic Commands

Run these to gather information:

```bash
# Check DNS configuration
scutil --dns | head -20

# Check network interfaces
ifconfig | grep -E "^[a-z]|inet "

# Test resolution
getent hosts api2.cursor.sh
nslookup api2.cursor.sh
dig api2.cursor.sh +short

# Check hosts file
cat /etc/hosts | grep cursor
```

## Why Marketplace Works But API Doesn't

- `marketplace.cursorapi.com` resolves through your current DNS
- `api2.cursor.sh` is blocked/filtered by your DNS resolver
- This is why switching DNS servers (8.8.8.8, 1.1.1.1) usually fixes it

## Still Not Working?

If none of the above work:

1. **Restart your Mac** - clears network stack issues
2. **Check System Settings → Network → Firewall** - ensure it's not blocking Cursor
3. **Contact your IT/admin** - if on corporate network, they may need to whitelist `api2.cursor.sh`
4. **Check Cursor logs** - Help → Show Logs for more details

## Verification

Once fixed, verify with:
```bash
nslookup api2.cursor.sh
# Should return IP addresses, not errors

curl -I https://api2.cursor.sh
# Should return HTTP headers, not connection errors
```
