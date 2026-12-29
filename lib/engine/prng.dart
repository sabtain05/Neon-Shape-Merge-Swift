const int _mask32 = 0xFFFFFFFF;

int _mul32(int a, int b) {
  final int aLo = a & 0xFFFF;
  final int aHi = (a >>> 16) & 0xFFFF;
  final int bLo = b & 0xFFFF;
  final int bHi = (b >>> 16) & 0xFFFF;
  return (((aLo * bLo) + (((aLo * bHi + aHi * bLo) & 0xFFFF) << 16))) & _mask32;
}

class Xoshiro128 {
  final List<int> state = [
    0x12345678,
    0x9ABCDEF0,
    0xFEDCBA98,
    0x76543210,
  ];

  static int _rotl(int x, int k) {
    final int u = x & _mask32;
    return ((u << k) | (u >>> (32 - k))) & _mask32;
  }

  static int _splitMix32(List<int> box) {
    box[0] = (box[0] + 0x9E3779B9) & _mask32;
    int z = box[0];
    z = _mul32(z ^ (z >>> 16), 0x85EBCA6B);
    z = _mul32(z ^ (z >>> 13), 0xC2B2AE35);
    return (z ^ (z >>> 16)) & _mask32;
  }

  void seed(int seedValue) {
    final box = [seedValue & _mask32];
    for (int i = 0; i < 4; i++) {
      state[i] = _splitMix32(box);
    }
  }

  int nextUint32() {
    final int res = (_rotl((state[0] + state[3]) & _mask32, 7) + state[0]) & _mask32;
    final int t = (state[1] << 9) & _mask32;
    state[2] = (state[2] ^ state[0]) & _mask32;
    state[3] = (state[3] ^ state[1]) & _mask32;
    state[1] = (state[1] ^ state[2]) & _mask32;
    state[0] = (state[0] ^ state[3]) & _mask32;
    state[2] = (state[2] ^ t) & _mask32;
    state[3] = _rotl(state[3], 11);
    return res;
  }

  int nextInt(int lo, int hi) {
    final int span = hi - lo + 1;
    return lo + (nextUint32() % span);
  }
}

int utcDateSeed([DateTime? now]) {
  final DateTime utc = (now ?? DateTime.now()).toUtc();
  return utc.year * 10000 + utc.month * 100 + utc.day;
}
