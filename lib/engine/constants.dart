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
