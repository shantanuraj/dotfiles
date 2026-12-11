import array
import importlib.util
from pathlib import Path
import socket
import threading
import time
import unittest
from unittest.mock import Mock, patch

spec = importlib.util.spec_from_file_location(
    "mac_ssh_proxy", Path(__file__).with_name("mac-ssh-proxy.py")
)
proxy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(proxy)


class RoutingTests(unittest.TestCase):
    def test_prefer_local(self):
        for alias, hosts in proxy.ROUTES.items():
            with self.subTest(alias=alias):
                connection = Mock()
                with patch.object(proxy, "connect_with_deadline", return_value=connection) as connect:
                    self.assertEqual(proxy.select_route(alias, 22), (hosts[0], connection))
                connect.assert_called_once_with(alias + ".local", 22)

    def test_fall_back_to_each_tailnet(self):
        for alias, hosts in proxy.ROUTES.items():
            for index in (1, 2):
                with self.subTest(alias=alias, index=index):
                    connection = Mock()
                    failures = [OSError("unreachable")] * index
                    with patch.object(proxy, "connect_with_deadline", side_effect=failures + [connection]) as connect:
                        self.assertEqual(proxy.select_route(alias, 2222), (hosts[index], connection))
                    self.assertEqual(
                        [call.args for call in connect.call_args_list],
                        [(host, 2222) for host in hosts[:index + 1]],
                    )

    def test_report_all_unreachable_routes(self):
        for alias, hosts in proxy.ROUTES.items():
            with self.subTest(alias=alias):
                with patch.object(proxy, "connect_with_deadline", side_effect=OSError("offline")):
                    with self.assertRaises(OSError) as raised:
                        proxy.select_route(alias, 22)
                self.assertIn("no reachable " + alias, str(raised.exception))
                for host in hosts:
                    self.assertIn(host, str(raised.exception))

    def test_bound_slow_dns_and_close_late_connection(self):
        release = threading.Event()
        closed = threading.Event()
        connection = Mock()
        connection.close.side_effect = closed.set

        def slow_connect(*args, **kwargs):
            release.wait(2)
            return connection

        with patch.object(proxy.socket, "create_connection", side_effect=slow_connect):
            try:
                start = time.monotonic()
                with self.assertRaises(TimeoutError):
                    proxy.connect_with_deadline("example.invalid", 22, timeout=0.03)
                self.assertLess(time.monotonic() - start, 0.5)
            finally:
                release.set()
            self.assertTrue(closed.wait(1), "Timed-out worker leaked its socket")

    def test_restore_blocking_mode(self):
        connection = Mock()
        with patch.object(proxy.socket, "create_connection", return_value=connection):
            self.assertIs(proxy.connect_with_deadline("example.invalid", 22), connection)
        connection.settimeout.assert_called_once_with(None)

    def test_propagate_connection_error(self):
        with patch.object(proxy.socket, "create_connection", side_effect=ConnectionRefusedError("refused")):
            with self.assertRaises(ConnectionRefusedError):
                proxy.connect_with_deadline("example.invalid", 22)

    def test_pass_live_socket_without_reconnecting(self):
        transport, receiver = socket.socketpair()
        connection, peer = socket.socketpair()
        with transport, receiver, connection, peer:
            receiver.settimeout(1)
            peer.settimeout(1)
            proxy.pass_socket(connection, transport.fileno())
            fds = array.array("i")
            data, ancillary, flags, address = receiver.recvmsg(1, socket.CMSG_SPACE(fds.itemsize))
            self.assertEqual(data, b"\0")
            self.assertEqual(ancillary[0][:2], (socket.SOL_SOCKET, socket.SCM_RIGHTS))
            fds.frombytes(ancillary[0][2][:fds.itemsize])
            with socket.socket(fileno=fds[0]) as received:
                connection.close()
                received.sendall(b"ping")
                self.assertEqual(peer.recv(4), b"ping")
                peer.sendall(b"pong")
                self.assertEqual(received.recv(4), b"pong")


if __name__ == "__main__":
    unittest.main()
