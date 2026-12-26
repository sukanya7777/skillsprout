"""Check packaged 64-bit native libraries without extracting archive paths."""
import struct
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as bundle:
    libraries = [name for name in bundle.namelist() if name.endswith('.so')
                 and ('/arm64-v8a/' in name or '/x86_64/' in name)]
    if not any('/arm64-v8a/' in name for name in libraries):
        sys.exit('Missing arm64 native libraries')
    for name in libraries:
        data = bundle.read(name)
        if data[:6] != b'\x7fELF\x02\x01':
            sys.exit('Unexpected ELF header in ' + name)
        offset = struct.unpack_from('<Q', data, 32)[0]
        length, count = struct.unpack_from('<HH', data, 54)
        loads = []
        for i in range(count):
            header = offset + length * i
            if struct.unpack_from('<I', data, header)[0] == 1:
                loads.append(struct.unpack_from('<Q', data, header + 48)[0])
        if not loads or min(loads) < 16384:
            sys.exit('Incompatible 16 KB alignment in ' + name)
        print(name, 'minimum LOAD alignment', min(loads))
