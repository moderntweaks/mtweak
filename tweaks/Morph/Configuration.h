// SPDX-License-Identifier: MIT
// A bounded settings message carried by Darwin notifications; no shared files or entitlements.
#ifndef MF_CONFIGURATION_H
#define MF_CONFIGURATION_H
#include <stdint.h>
#define MF_CONFIG_NOTIFICATION "dev.mtweak.morph.configuration.v1"
#define MF_CONFIG_MAGIC UINT64_C(0x4d46000100000000)
static inline unsigned mf_config_clamp(unsigned n,unsigned lo,unsigned hi) {return n<lo?lo:n>hi?hi:n;}
static inline uint64_t mf_config_pack(unsigned mode,unsigned scale,unsigned intensity,int guides,int rotate) {
    return MF_CONFIG_MAGIC|(mode&3)|((uint64_t)mf_config_clamp(scale,72,115)<<2)|((uint64_t)mf_config_clamp(intensity,25,120)<<10)|((uint64_t)!!guides<<18)|((uint64_t)!!rotate<<19);
}
static inline int mf_config_valid(uint64_t s) {
    unsigned scale=(s>>2)&255,intensity=(s>>10)&255;
    return (s&~UINT64_C(0xfffff))==MF_CONFIG_MAGIC && scale>=72 && scale<=115 && intensity>=25 && intensity<=120;
}
#endif
