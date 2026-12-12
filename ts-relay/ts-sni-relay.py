#!/usr/bin/env python3
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
"""Hardened TLS SNI passthrough relay for *.tailscale.com.

Listens dual-stack on [::]:PORT (falling back to 0.0.0.0:PORT), inspects only
the TLS ClientHello SNI without terminating TLS, validates the hostname against
a strict *.tailscale.com RFC pattern, resolves upstream live via system DNS,
and pipes TCP bytes end-to-end with connection caps and idle timeouts.

Usage: python3 ts-sni-relay.py [port]   (port 443 needs CAP_NET_BIND_SERVICE)
"""
import asyncio
import ipaddress
import re
import socket
import sys

# Strict RFC-1035/1123 subdomain pattern: requires at least one valid label
# before .tailscale.com (rejects bare apex, leading/trailing hyphens, empty
# labels such as "..tailscale.com", and non-ASCII bytes).
ALLOWED_HOST_RE = re.compile(
    r"^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?"
    r"(?:\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\.tailscale\.com$"
)
MAX_HOSTNAME_LEN = 253
# RFC 5246 caps a single TLS plaintext record payload at 16384 bytes (+5 header).
MAX_TLS_RECORD_LEN = 16384
MAX_CONNS = 256
HANDSHAKE_TIMEOUT = 10.0
UPSTREAM_TIMEOUT = 10.0
IDLE_TIMEOUT = 300.0
CLOSE_TIMEOUT = 2.0

_active_conns = 0


def _parse_port(argv: list[str]) -> int:
    """Validate optional CLI listen port (1-65535); defaults to 443."""
    if len(argv) <= 1:
        return 443
    try:
        port = int(argv[1])
    except ValueError:
        print(f"invalid port {argv[1]!r}: must be integer 1-65535", flush=True)
        raise SystemExit(2)
    if not 1 <= port <= 65535:
        print(f"invalid port {port}: must be 1-65535", flush=True)
        raise SystemExit(2)
    return port


LISTEN_PORT = _parse_port(sys.argv)


def parse_sni(data: bytes) -> bytes | None:
    """Extract the SNI hostname bytes from a TLS ClientHello record.

    Why: Allows routing *.tailscale.com without terminating client TLS.
    Edge cases: Returns None on truncated records, non-ClientHello handshakes,
    missing server_name extension, or malformed length fields.
    """
    try:
        if len(data) < 5 or data[0] != 0x16:
            return None
        rec_len = int.from_bytes(data[3:5], "big")
        if rec_len > MAX_TLS_RECORD_LEN or len(data) < 5 + rec_len:
            return None
        # Slice strictly to the first TLS record boundary to ignore trailing bytes.
        hs = data[5:5 + rec_len]
        if len(hs) < 4 or hs[0] != 0x01:
            return None
        hs_len = int.from_bytes(hs[1:4], "big")
        if len(hs) < 4 + hs_len:
            return None
        # Skip handshake header (4), client_version (2), and random (32).
        p = 4 + 2 + 32
        if p + 1 > len(hs):
            return None
        sid_len = hs[p]
        p += 1 + sid_len
        if p + 2 > len(hs):
            return None
        cs_len = int.from_bytes(hs[p:p + 2], "big")
        p += 2 + cs_len
        if p + 1 > len(hs):
            return None
        cm_len = hs[p]
        p += 1 + cm_len
        if p + 2 > len(hs):
            return None
        ext_total = int.from_bytes(hs[p:p + 2], "big")
        p += 2
        end = min(p + ext_total, len(hs))
        while p + 4 <= end:
            etype = int.from_bytes(hs[p:p + 2], "big")
            elen = int.from_bytes(hs[p + 2:p + 4], "big")
            p += 4
            if p + elen > end:
                break
            if etype == 0:  # TLS extension: server_name
                ed = hs[p:p + elen]
                if len(ed) < 2:
                    return None
                lst_len = int.from_bytes(ed[0:2], "big")
                lst_end = min(2 + lst_len, len(ed))
                q = 2
                while q + 3 <= lst_end:
                    ntype = ed[q]
                    nlen = int.from_bytes(ed[q + 1:q + 3], "big")
                    q += 3
                    if q + nlen > lst_end:
                        break
                    if ntype == 0:  # host_name
                        return bytes(ed[q:q + nlen])
                    q += nlen
                return None
            p += elen
        return None
    except Exception:
        return None


def validate_host(sni: bytes | None) -> str | None:
    """Validate SNI bytes as a lowercase RFC *.tailscale.com hostname.

    Returns normalized ASCII hostname string on match, or None on rejection.
    """
    if not sni or len(sni) > MAX_HOSTNAME_LEN:
        return None
    try:
        host = sni.decode("ascii").lower()
    except UnicodeDecodeError:
        return None
    if not ALLOWED_HOST_RE.fullmatch(host):
        return None
    return host


async def close_writer(writer: asyncio.StreamWriter) -> None:
    """Close an asyncio StreamWriter and await transport cleanup safely."""
    try:
        if not writer.is_closing():
            writer.close()
        await asyncio.wait_for(writer.wait_closed(), timeout=CLOSE_TIMEOUT)
    except Exception:
        pass


async def pipe(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
    """Copy bytes from reader to writer until EOF, idle timeout, or error."""
    try:
        while True:
            chunk = await asyncio.wait_for(reader.read(65536), timeout=IDLE_TIMEOUT)
            if not chunk:
                break
            writer.write(chunk)
            await writer.drain()
    except Exception:
        pass
    finally:
        await close_writer(writer)


async def resolve_upstream(host: str) -> str | None:
    """Resolve host via live system DNS (AF_UNSPEC, IPv4 preferred).

    Safety: Rejects loopback and unspecified addresses to prevent local
    self-loops, while intentionally permitting Mihomo fake-IP ranges
    (198.18.0.0/16 and fdfe:dcba:9876::/64) used by the host TUN layer.
    """
    loop = asyncio.get_running_loop()
    try:
        infos = await asyncio.wait_for(
            loop.getaddrinfo(host, 443, family=socket.AF_UNSPEC, type=socket.SOCK_STREAM),
            timeout=HANDSHAKE_TIMEOUT,
        )
    except (socket.gaierror, asyncio.TimeoutError, OSError):
        return None

    # Prefer IPv4 addresses first, then fall back to IPv6.
    ordered = [i for i in infos if i[0] == socket.AF_INET] + [
        i for i in infos if i[0] == socket.AF_INET6
    ]
    for info in ordered:
        ip_str = info[4][0]
        try:
            addr = ipaddress.ip_address(ip_str)
        except ValueError:
            continue
        if addr.is_loopback or addr.is_unspecified or addr.is_multicast:
            continue
        return ip_str
    return None


async def handle(client_r: asyncio.StreamReader, client_w: asyncio.StreamWriter) -> None:
    """Handle one incoming TCP connection and relay valid *.tailscale.com TLS."""
    global _active_conns
    peer = client_w.get_extra_info("peername")

    # Shed excess connections immediately before reading to protect FDs.
    if _active_conns >= MAX_CONNS:
        print(f"drop max_conns={MAX_CONNS} from={peer}", flush=True)
        await close_writer(client_w)
        return

    _active_conns += 1
    up_w: asyncio.StreamWriter | None = None
    buf = b""
    loop = asyncio.get_running_loop()
    deadline = loop.time() + HANDSHAKE_TIMEOUT
    try:
        # Read the complete first TLS ClientHello record under one cumulative deadline;
        # reject non-TLS traffic immediately on byte 0.
        while True:
            remaining = deadline - loop.time()
            if remaining <= 0:
                print(f"drop handshake_timeout from={peer}", flush=True)
                return
            chunk = await asyncio.wait_for(client_r.read(4096), timeout=remaining)
            if not chunk:
                return
            buf += chunk
            if buf[0] != 0x16:
                print(f"drop non-tls first_byte=0x{buf[0]:02x} from={peer}", flush=True)
                return
            if len(buf) >= 5:
                rec_len = int.from_bytes(buf[3:5], "big")
                if rec_len > MAX_TLS_RECORD_LEN:
                    print(f"drop oversized_tls_record={rec_len} from={peer}", flush=True)
                    return
                if len(buf) >= 5 + rec_len:
                    break
            if len(buf) > 5 + MAX_TLS_RECORD_LEN:
                return

        sni = parse_sni(buf)
        host = validate_host(sni)
        if not host:
            print(f"drop invalid_or_disallowed_sni={sni!r} from={peer}", flush=True)
            return

        ip = await resolve_upstream(host)
        if not ip:
            print(f"dns fail host={host}", flush=True)
            return

        # Open plain TCP upstream (no TLS termination) and forward ClientHello verbatim.
        up_r, up_w = await asyncio.wait_for(
            asyncio.open_connection(ip, 443),
            timeout=UPSTREAM_TIMEOUT,
        )
        print(f"relay {peer} sni={host} -> {ip}", flush=True)
        up_w.write(buf)
        await up_w.drain()
        await asyncio.gather(pipe(client_r, up_w), pipe(up_r, client_w))
    except Exception as exc:
        print(f"conn error from={peer}: {exc!r}", flush=True)
    finally:
        if up_w is not None:
            await close_writer(up_w)
        await close_writer(client_w)
        _active_conns -= 1


async def main() -> None:
    """Start the dual-stack SNI relay server and serve until stopped."""
    try:
        sock = socket.create_server(("::", LISTEN_PORT), family=socket.AF_INET6, dualstack_ipv6=True)
        srv = await asyncio.start_server(handle, sock=sock)
        bind_desc = f"[::]:{LISTEN_PORT} (dual-stack)"
    except OSError:
        srv = await asyncio.start_server(handle, "0.0.0.0", LISTEN_PORT)
        bind_desc = f"0.0.0.0:{LISTEN_PORT} (ipv4-only)"
    print(f"ts-sni-relay listening on {bind_desc}", flush=True)
    async with srv:
        await srv.serve_forever()


if __name__ == "__main__":
    asyncio.run(main())
