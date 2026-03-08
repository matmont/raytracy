#ifndef VEC3_H
#define VEC3_H

#include <cmath>
#include <iostream>
#include <curand_kernel.h>

class vec3
{
public:
    float e[3];

    __host__ __device__ ~vec3() = default;

    __host__ __device__ vec3() : e{0, 0, 0} {}
    __host__ __device__ vec3(float e0, float e1, float e2) : e{e0, e1, e2} {}

    __host__ __device__ float x() const { return e[0]; }
    __host__ __device__ float y() const { return e[1]; }
    __host__ __device__ float z() const { return e[2]; }

    __host__ __device__ vec3 operator-() const { return vec3(-e[0], -e[1], -e[2]); }
    __host__ __device__ float operator[](int i) const { return e[i]; }
    __host__ __device__ float &operator[](int i) { return e[i]; }

    __device__ vec3 &operator+=(const vec3 &v)
    {
        e[0] += v[0];
        e[1] += v[1];
        e[2] += v[2];
        return *this;
    }

    __device__ vec3 &operator*=(const float d)
    {
        e[0] *= d;
        e[1] *= d;
        e[2] *= d;
        return *this;
    }

    __device__ vec3 operator*=(const vec3 &v)
    {
        e[0] *= v.e[0];
        e[1] *= v.e[1];
        e[2] *= v.e[2];
        return *this;
    }

    __device__ vec3 &operator/=(float t)
    {
        return *this *= 1 / t;
    }

    __device__ float length() const
    {
        return std::sqrt(length_squared());
    }

    __device__ float length_squared() const
    {
        return e[0] * e[0] + e[1] * e[1] + e[2] * e[2];
    }

    // static vec3 random(pcg32 &rng)
    // {
    //     return vec3(rng.uniform(0, 1), rng.uniform(0, 1), rng.uniform(0, 1));
    // }

    // static vec3 random(float min, float max, pcg32 &rng)
    // {
    //     return vec3(rng.uniform(min, max), rng.uniform(min, max), rng.uniform(min, max));
    // }
};

using point3 = vec3;

__host__ inline std::ostream &operator<<(std::ostream &out, const vec3 &v)
{
    return out << v.e[0] << ' ' << v.e[1] << ' ' << v.e[2];
}

__host__ __device__ inline vec3 operator+(const vec3 &u, const vec3 &v)
{
    return vec3(u.e[0] + v.e[0], u.e[1] + v.e[1], u.e[2] + v.e[2]);
}

__host__ __device__ inline vec3 operator-(const vec3 &u, const vec3 &v)
{
    return vec3(u.e[0] - v.e[0], u.e[1] - v.e[1], u.e[2] - v.e[2]);
}

__host__ __device__ inline vec3 operator*(const vec3 &u, const vec3 &v)
{
    return vec3(u.e[0] * v.e[0], u.e[1] * v.e[1], u.e[2] * v.e[2]);
}

__host__ __device__ inline vec3 operator*(float t, const vec3 &v)
{
    return vec3(t * v.e[0], t * v.e[1], t * v.e[2]);
}

__host__ __device__ inline vec3 operator*(const vec3 &v, float t)
{
    return t * v;
}

__host__ __device__ inline vec3 operator/(const vec3 &v, float t)
{
    return (1 / t) * v;
}

__device__ inline float dot(const vec3 &u, const vec3 &v)
{
    return u.e[0] * v.e[0] + u.e[1] * v.e[1] + u.e[2] * v.e[2];
}

__device__ inline vec3 cross(const vec3 &u, const vec3 &v)
{
    return vec3(u.e[1] * v.e[2] - u.e[2] * v.e[1],
                u.e[2] * v.e[0] - u.e[0] * v.e[2],
                u.e[0] * v.e[1] - u.e[1] * v.e[0]);
}

__device__ inline vec3 unit_vector(const vec3 &v)
{
    return v / v.length();
}

__device__ inline vec3 random_unit_vector(curandState *local_rand_state)
{
    vec3 p;
    do
    {
        p = 2.0f * vec3(curand_uniform(local_rand_state), curand_uniform(local_rand_state), curand_uniform(local_rand_state)) - vec3(1, 1, 1);
    } while (p.length_squared() >= 1.0f);
    return p;
}
// inline vec3 random_on_hemisphere(const vec3 &normal, pcg32 &rng)
// {
//     vec3 random_vec = random_unit_vector(rng);
//     if (dot(random_vec, normal) > 0)
//     {
//         return random_vec;
//     }
//     else
//     {
//         return -random_vec;
//     }
// }

__device__ inline vec3 reflect(const vec3 &v, const vec3 &n)
{
    return v - 2 * dot(v, n) * n;
}

#endif