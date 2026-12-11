#!/usr/bin/env python3
# Sibling Docs: ts-relay/README.md | Decisions: ts-relay/DECISIONS.md
"""TLS SNI relay for *.tailscale.com (bypass IP-blocked controlplane/DERP).

Listens on 0.0.0.0:PORT, peeks SNI from TLS ClientHello (no TLS termination),
resolves the SNI hostname live via system DNS and opens TLS upstream with the
SAME SNI. Only *.tailscale.com is forwarded, everything else is dropped.

Usage: python3 ts-sni-relay.py [port]   (port 443 needs root)
"""
import asyncio
import socket
import sys

def _parse_port(argv: list[str]) -> int:
    """Return listen port from argv with validation."""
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
ALLOWED_SUFFIX = b".tailscale.com"
READ_TIMEOUT = 10


def parse_sni(data: bytes) -> bytes | None:
    """Extract SNI hostname from a TLS ClientHello. Returns None if unparseable."""
    try:
        if len(data) < 5 or data[0] != 0x16:
            return None  # not TLS handshake
        rec_len = int.from_bytes(data[3:5], "big")
        if len(data) < 5 + rec_len:
            return None  # fragmented, caller should read more
        hs = data[5:]
        if len(hs) < 4 or hs[0] != 0x01:
            return None  # not ClientHello
        hs_len = int.from_bytes(hs[1:4], "big")
        if len(hs) < 4 + hs_len:
            return None
        p = 4 + 2 + 32  # skip hs header + client_version + random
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
        end = p + ext_total
        while p + 4 <= min(end, len(hs)):
            etype = int.from_bytes(hs[p:p + 2], "big")
            elen = int.from_bytes(hs[p + 2:p + 4], "big")
            p += 4
            if p + elen > len(hs):
                break
            if etype == 0:  # server_name
                ed = hs[p:p + elen]
                if len(ed) < 2:
                    return None
                lst_len = int.from_bytes(ed[0:2], "big")
                q = 2
                while q + 3 <= len(ed):
                    ntype = ed[q]
                    nlen = int.from_bytes(ed[q + 1:q + 3], "big")
                    q += 3
                    if q + nlen > len(ed):
                        break
                    if ntype == 0:
                        return bytes(ed[q:q + nlen])
                    q += nlen
                return None
            p += elen
        return None
    except Exception:
        return None


async def pipe(reader: asyncio.StreamReader, writer: asyncio.StreamWriter):
    try:
        while True:
            chunk = await reader.read(65536)
            if not chunk:
                break
            writer.write(chunk)
            await writer.drain()
    except Exception:
        pass
    finally:
        try:
            writer.close()
        except Exception:
            pass


async def handle(client_r: asyncio.StreamReader, client_w: asyncio.StreamWriter):
    peer = client_w.get_extra_info("peername")
    buf = b""
    try:
        # Read full first TLS record (may arrive fragmented)
        while True:
            chunk = await asyncio.wait_for(client_r.read(4096), READ_TIMEOUT)
            if not chunk:
                client_w.close()
                return
            buf += chunk
            if len(buf) >= 5 and buf[0] == 0x16:
                rec_len = int.from_bytes(buf[3:5], "big")
                if len(buf) >= 5 + rec_len:
                    break
            if len(buf) > 65536:
                client_w.close()
                return
        sni = parse_sni(buf)
        if not sni or not sni.lower().endswith(ALLOWED_SUFFIX):
            print(f"drop non-tailscale sni={sni!r} from={peer}", flush=True)
            client_w.close()
            return
        host = sni.decode("ascii", "ignore")
        # Resolve live via system DNS (NOT pinned: follows infra changes)
        loop = asyncio.get_running_loop()
        try:
            infos = await loop.getaddrinfo(host, 443, family=socket.AF_INET, type=socket.SOCK_STREAM)
        except socket.gaierror:
            infos = []
        if not infos:
            print(f"dns fail host={host}", flush=True)
            client_w.close()
            return
        ip = infos[0][4][0]
        # Plain TCP upstream (NO local TLS handshake!): the client's own
        # ClientHello is forwarded verbatim so the TLS session stays
        # end-to-end with the original SNI. Terminating here would break it.
        up_r, up_w = await asyncio.wait_for(
            asyncio.open_connection(ip, 443),
            READ_TIMEOUT,
        )
        print(f"relay {peer} sni={host} -> {ip}", flush=True)
        up_w.write(buf)  # forward the buffered ClientHello bytes verbatim
        await up_w.drain()
        await asyncio.gather(pipe(client_r, up_w), pipe(up_r, client_w))
    except Exception as e:
        print(f"conn error from={peer}: {e!r}", flush=True)
        try:
            client_w.close()
        except Exception:
            pass


async def main():
    srv = await asyncio.start_server(handle, "0.0.0.0", LISTEN_PORT)
    print(f"ts-sni-relay listening on 0.0.0.0:{LISTEN_PORT}", flush=True)
    async with srv:
        await srv.serve_forever()


if __name__ == "__main__":
    asyncio.run(main())
