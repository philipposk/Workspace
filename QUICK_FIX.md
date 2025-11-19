# Quick Fix for Cursor DNS Issue

## The Problem
- `nslookup` and `dig` fail with: `isc_socket_bind: address not available`
- Cursor can't connect to `api2.cursor.sh`
- Works on mobile hotspot too, so it's a local macOS issue

## Immediate Fix (Copy & Paste)

Open Terminal and run these commands one by one:

```bash
# 1. Flush DNS cache
sudo dscacheutil -flushcache
sudo killall -HUP mDNSResponder

# 2. Set public DNS servers
sudo networksetup -setdnsservers Wi-Fi 8.8.8.8 1.1.1.1

# 3. Test (should work now)
getent hosts api2.cursor.sh
```

**If Step 2 fails**, find your interface name first:
```bash
networksetup -listallnetworkservices
```
Then use that name instead of "Wi-Fi" (e.g., "USB 10/100/1000 LAN" or "Ethernet")

## If That Doesn't Work

### Option A: Restart Your Mac
Often fixes socket binding issues by resetting the network stack.

### Option B: Check for VPN/Filters
1. **System Settings → Network → VPN & Filters**
2. Disconnect any VPN temporarily
3. Test Cursor again

### Option C: Check Firewall Apps
- Little Snitch
- Lulu
- Radio Silence
- Antivirus "web shield"

Temporarily disable and test.

### Option D: Reset Network Location
1. **System Settings → Network → Location → Edit Locations**
2. Click **+** to create new location
3. Select new location
4. Reconfigure Wi-Fi
5. Test Cursor

## Why This Happens

The `isc_socket_bind: address not available` error means macOS can't create a UDP socket for DNS queries. Common causes:

1. **VPN/Filter blocking socket creation** (most common)
2. **Network interface not properly bound**
3. **Firewall blocking outbound DNS**
4. **Corrupted network stack** (fixed by restart)

## Verification

After fixing, verify with:
```bash
# This should return IP addresses
getent hosts api2.cursor.sh

# Or test HTTP connection
curl -I https://api2.cursor.sh
```

Then restart Cursor - it should connect automatically.

## Still Stuck?

If nothing works:
1. Restart your Mac
2. Check System Settings → Network → Firewall
3. Contact your IT/admin if on corporate network
4. Check Cursor logs: Help → Show Logs
