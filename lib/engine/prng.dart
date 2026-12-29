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
