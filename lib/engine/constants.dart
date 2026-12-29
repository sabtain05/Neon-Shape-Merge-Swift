import 'dart:ui';

const double kBoxWidth = 600.0;
const double kBoxHeight = 750.0;
const double kDangerOffsetY = 88.0;
const double kSpawnOffsetY = 26.0;
const double kGravity = 2000.0;
const double kFixedDt = 1.0 / 120.0;
const int kSubsteps = 8;
const double kRestitution = 0.2;
const double kFriction = 0.99;
const double kDropCooldown = 0.45;

const String kFirebaseDbUrl =
    'https://neonshapemerge-default-rtdb.firebaseio.com';

const Color kBgColor = Color(0xFF0A0F1E);
const Color kPanelBg = Color(0xFF0F1428);
const Color kBoxBorderBg = Color(0xFF283C64);
const Color kNeonCyan = Color(0xFF00FFFF);
const Color kNeonGold = Color(0xFFFFD700);
const Color kDangerRed = Color(0xFFFF1E38);

const List<Color> kLevelColors = [
  Color(0xFF00FFFF),
  Color(0xFFFF00FF),
  Color(0xFF00FF6E),
  Color(0xFFFFF028),
  Color(0xFFFF9100),
  Color(0xFFFF55AF),
  Color(0xFF9B46FF),
  Color(0xFF00FAAA),
  Color(0xFFFFD700),
  Color(0xFFFFFFFF),
];

const List<double> kLevelRadii = [
  16.0,
  21.0,
  27.0,
  35.0,
  46.0,
  60.0,
  78.0,
  101.0,
  131.0,
  170.0,
];
