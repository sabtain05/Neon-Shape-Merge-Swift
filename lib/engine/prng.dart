const int _mask32 = 0xFFFFFFFF;

int _mul32(int a, int b) {
  final int aLo = a & 0xFFFF;
  final int aHi = (a >>> 16) & 0xFFFF;
