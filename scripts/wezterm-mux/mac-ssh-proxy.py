#!/usr/bin/env python3
"""Select a Mac's reachable route and pass its socket to SSH (ProxyUseFDpass)."""

import argparse
import array
import os
import socket
import sys
import threading

ROUTES = {
    host: tuple(host + suffix for suffix in (
        ".local", ".cuscus-vibe.ts.net", ".auxois-tet.ts.net",
    ))
    for host in ("mba-2", "mbp-5")
}
TIMEOUT = 2.0


def connect_with_deadline(host, port, timeout=TIMEOUT):
    """Bound DNS lookup plus TCP connection, not just socket.connect()."""
    condition = threading.Condition()
    result = []
    expired = False

    def worker():
        try:
            value = socket.create_connection((host, port), timeout=timeout)
            value.settimeout(None)
        except OSError as error:
            value = error
        with condition:
            if expired:
                if not isinstance(value, OSError):
                    value.close()
            else:
                result.append(value)
                condition.notify()

    # A resolver blocked in libc must not prevent the proxy from exiting.
    threading.Thread(target=worker, daemon=True).start()
    with condition:
        if not condition.wait_for(lambda: result, timeout):
            expired = True
            raise TimeoutError("DNS/TCP deadline exceeded")
    value = result[0]
    if isinstance(value, OSError):
        raise value
    return value


def select_route(alias, port):
    errors = []
    for host in ROUTES[alias]:
        try:
            return host, connect_with_deadline(host, port)
        except OSError as error:
            errors.append("{}: {}".format(host, error))
    raise OSError("no reachable {} SSH route\n{}".format(alias, "\n".join(errors)))


def pass_socket(connection, output_fd):
    # Passing the connected socket avoids a second DNS lookup/TCP connection
    # and leaves no relay process running for the lifetime of the SSH session.
    with socket.socket(fileno=os.dup(output_fd)) as channel:
        channel.sendmsg(
            [b"\0"],
            [(socket.SOL_SOCKET, socket.SCM_RIGHTS,
              array.array("i", [connection.fileno()]))],
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("alias", choices=tuple(ROUTES))
    parser.add_argument("port", nargs="?", type=int, default=22)
    parser.add_argument("--print-route", action="store_true")
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error("port must be between 1 and 65535")
    try:
        host, connection = select_route(args.alias, args.port)
        with connection:
            if args.print_route:
                print("{} ({})".format(host, connection.getpeername()[0]))
            else:
                pass_socket(connection, sys.stdout.fileno())
    except OSError as error:
        print("{}: {}".format(args.alias, error), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
