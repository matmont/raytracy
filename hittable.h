#ifndef HITTABLE_H
#define HITTABLE_H

#include <memory>
#include "ray_tracing.h"
#include "ray.h"
#include "vec3.h"

class material;

class hit_record
{
public:
    double t;
    point3 p;
    vec3 normal;
    const material *mat = nullptr;
    bool front_face;
    void set_face_normal(const ray &r, const vec3 &outward_normal)
    {
        front_face = dot(r.direction(), outward_normal) < 0;
        normal = front_face ? outward_normal : -outward_normal;
    }
};

class hittable
{
public:
    virtual ~hittable() = default;

    virtual bool hit(const ray &r, interval ray_t, hit_record &rec) const = 0;
};

#endif
