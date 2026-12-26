#pragma once
#include <stdint.h>
// MultitouchSupport'un parmak kaydı (96 bayt).
typedef struct { float x, y; } KVec;
typedef struct {
    int32_t frame;
    double timestamp;
    int32_t identifier;
    int32_t state;      // 3-4: dokunuyor, 5+: kalkıyor
    int32_t fingerID, handID;
    KVec pos, vel;      // 0...1
    float size;
    int32_t pressure;
    float angle, majorAxis, minorAxis;
    KVec mmPos, mmVel;
    int32_t unk1, unk2;
    float density;
} KTouch;
