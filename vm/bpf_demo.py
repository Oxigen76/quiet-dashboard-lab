"""Harmless stand-in for one reported BPFDoor behaviour. Reads no packets and exits."""
import ctypes
import socket
import struct

SO_ATTACH_FILTER = 26

# One classic BPF instruction: "return 0", which drops every packet.
program = ctypes.create_string_buffer(struct.pack("HBBI", 0x06, 0, 0, 0))
fprog = struct.pack("HL", 1, ctypes.addressof(program))

with socket.socket(socket.AF_PACKET, socket.SOCK_RAW, 0) as s:
    s.setsockopt(socket.SOL_SOCKET, SO_ATTACH_FILTER, fprog)
    print("Filter attached. No packets read. Closing.")
