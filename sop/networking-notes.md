# Networking notes

Short notes in my own words for the checks in the SOPs.

## TCP/IP layers

The TCP/IP model is usually taught as four layers:

- **Link**: moving frames on one local network segment (Ethernet, Wi-Fi). MAC addresses live here. `ip link` shows it.
- **Internet**: moving packets between networks with IP addresses and routes. `ip addr`, `ip route`, `ping` and `traceroute` test this layer.
- **Transport**: TCP (connection based, ordered, retried) and UDP (no connection, no retry). Ports identify the service on a host. `ss -tulpn` shows which ports are listening.
- **Application**: the protocol the service speaks, such as HTTP, DNS or SSH. `curl` and `dig` test this layer.

Troubleshooting tip: work from the bottom up. If ping to the host fails, there is no point checking HTTP yet.

## DNS

DNS turns names into IP addresses. A client asks the resolver listed in `/etc/resolv.conf` (on Ubuntu this is often the local `systemd-resolved` stub at 127.0.0.53), which asks other servers and caches the answer for the record's TTL.

Common record types: `A` (IPv4 address), `AAAA` (IPv6 address), `CNAME` (alias to another name), `MX` (mail server), `PTR` (address back to name).

Signs of a DNS problem: `ping <ip>` works but `ping <name>` fails, or `dig` returns no answer or SERVFAIL.

## DHCP

DHCP hands a host its IP address, subnet mask, default gateway and DNS servers when it joins a network. The exchange is Discover, Offer, Request, Acknowledge. The address is leased for a set time and renewed before it runs out.

Signs of a DHCP problem: the interface has no IPv4 address, or has a 169.254.x.x link-local address, or has no default route. In VirtualBox, the NAT adapter and host-only adapter each have their own DHCP server.

## LAN versus WAN

- **LAN**: a local network in one place, such as a home, office floor or the VirtualBox host-only network. Fast, low latency, usually private address ranges (10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16).
- **WAN**: connects LANs over long distances, such as the internet or a company link between sites. Slower and less under your control.
- The router or gateway sits between them. NAT lets many private LAN addresses share one public address on the WAN side.

In this lab, the Zabbix server and the VM talk over a LAN (host-only network). The VM reaches the internet for apt packages over the NAT adapter, which acts as its WAN path.
