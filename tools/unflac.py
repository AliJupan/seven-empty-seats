"""Turns FLAC files, which Godot can't read, into WAV files beside them.
python -I tools/unflac.py file.flac [more.flac]"""
import struct
import sys
import wave
from concurrent.futures import ProcessPoolExecutor

FIXED = [[], [1], [2, -1], [3, -3, 1], [4, -6, 4, -1]]


class Bits:
    def __init__(self, data):
        self.data, self.at, self.held, self.count = data, 0, 0, 0

    def take(self, n):
        while self.count < n:
            self.held = (self.held << 8) | self.data[self.at]
            self.at += 1
            self.count += 8
        self.count -= n
        out = self.held >> self.count
        self.held &= (1 << self.count) - 1
        return out

    def signed(self, n):
        value = self.take(n) if n else 0
        return value - (1 << n) if n and value >> (n - 1) else value

    def zeros(self):
        n = 0
        while self.held == 0:
            n += self.count
            self.held, self.count = self.data[self.at], 8
            self.at += 1
        lead = self.count - self.held.bit_length()
        self.count -= lead + 1
        self.held &= (1 << self.count) - 1
        return n + lead

    def align(self):
        self.count -= self.count % 8
        self.held &= (1 << self.count) - 1


def rest(bits, size, order):
    wide = 5 if bits.take(2) else 4
    parts = bits.take(4)
    out = []
    for part in range(1 << parts):
        n = (size >> parts) - (order if part == 0 else 0)
        rice = bits.take(wide)
        if rice == (1 << wide) - 1:
            raw = bits.take(5)
            out += [bits.signed(raw) for _ in range(n)]
            continue
        for _ in range(n):
            value = (bits.zeros() << rice) | (bits.take(rice) if rice else 0)
            out.append(-(value + 1 >> 1) if value & 1 else value >> 1)
    return out


def part(bits, size, depth):
    bits.take(1)
    kind = bits.take(6)
    lost = bits.zeros() + 1 if bits.take(1) else 0
    depth -= lost
    if kind == 0:
        out = [bits.signed(depth)] * size
    elif kind == 1:
        out = [bits.signed(depth) for _ in range(size)]
    else:
        order = kind - 31 if kind >= 32 else kind - 8
        out = [bits.signed(depth) for _ in range(order)]
        shift = 0
        if kind >= 32:
            fine = bits.take(4) + 1
            shift = bits.signed(5)
            weights = [bits.signed(fine) for _ in range(order)]
        else:
            weights = FIXED[order]
        for one in rest(bits, size, order):
            out.append(one + (sum(w * out[-1 - i] for i, w in enumerate(weights)) >> shift))
    return [one << lost for one in out] if lost else out


def turn(path):
    data = open(path, "rb").read()
    start = data.index(b"fLaC") + 4
    last = False
    while not last:
        last, kind = data[start] >> 7, data[start] & 127
        size = int.from_bytes(data[start + 1:start + 4], "big")
        if kind == 0:
            info = int.from_bytes(data[start + 14:start + 22], "big")
            rate, ways, depth, whole = info >> 44, (info >> 41 & 7) + 1, (info >> 36 & 31) + 1, info & (1 << 36) - 1
        start += 4 + size
    bits = Bits(data)
    bits.at = start
    sound = [[] for _ in range(ways)]
    while len(sound[0]) < whole:
        assert bits.take(15) == 0x7FFC, path
        bits.take(1)
        sizes, rates, way = bits.take(4), bits.take(4), bits.take(4)
        bits.take(4)
        lead = 8 - (bits.take(8) ^ 255).bit_length()
        for _ in range(max(0, lead - 1)):
            bits.take(8)
        size = {1: 192}.get(sizes) or (576 << sizes - 2 if sizes < 6 else bits.take(8) + 1 if sizes == 6 else bits.take(16) + 1 if sizes == 7 else 256 << sizes - 8)
        if rates >= 12:
            bits.take(8 if rates == 12 else 16)
        bits.take(8)
        if way < 8:
            now = [part(bits, size, depth) for _ in range(way + 1)]
        else:
            a = part(bits, size, depth + (way == 9))
            b = part(bits, size, depth + (way != 9))
            if way == 8:
                b = [x - y for x, y in zip(a, b)]
            elif way == 9:
                a = [x + y for x, y in zip(a, b)]
            else:
                mid = [x * 2 | y & 1 for x, y in zip(a, b)]
                a, b = [m + y >> 1 for m, y in zip(mid, b)], [m - y >> 1 for m, y in zip(mid, b)]
            now = [a, b]
        bits.align()
        bits.take(16)
        for one, more in zip(sound, now):
            one += more
    # Both sides become one, with 16 bits
    down = 1 << max(0, depth - 16)
    mono = [max(-32768, min(32767, sum(x) // len(x) // down)) for x in zip(*sound)]
    with wave.open(path[:-5] + ".wav", "wb") as out:
        out.setparams((1, 2, rate, 0, "NONE", ""))
        out.writeframes(struct.pack("<%dh" % len(mono), *mono))
    return "%s %d Hz %d bit %.2f s peak %d" % (path.split("/")[-1], rate, depth, len(mono) / rate, max(map(abs, mono)))


if __name__ == "__main__":
    with ProcessPoolExecutor() as pool:
        for line in pool.map(turn, sys.argv[1:]):
            print(line)
