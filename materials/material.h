#ifndef MATERIAL_H
#define MATERIAL_H

#include "../ray_tracing.h"

class hit_record;

class material
{
public:
    virtual ~material() = default;

    virtual bool scatter(
        const ray &r_in, const hit_record &rec, color &attenuation, ray &scattered, pcg32 &rng) const
    {
        return false;
    }
};

#endif
