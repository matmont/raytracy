#ifndef RAY_H
#define RAY_H

#include "vec3.cu"

class ray
{
private:
    point3 m_origin;
    vec3 m_direction;

public:
    __device__ ray() {}
    __device__ ray(const point3 &origin, const vec3 &direction) : m_origin(origin), m_direction(direction) {}

    __device__ const point3 &origin() const { return m_origin; }
    __device__ const vec3 &direction() const { return m_direction; }

    /**
     * Parametric equation of a ray with origin and direction defined.
     * t serves as guide to move along the ray (with 0 being origin)
     */
    __device__ point3 at(double t) const
    {
        return m_origin + (t * m_direction);
    }
};

#endif