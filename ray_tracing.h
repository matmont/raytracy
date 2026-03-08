#ifndef RTWEEKEND_H
#define RTWEEKEND_H

#include <cmath>
#include <iostream>
#include <limits>
#include <memory>
#include <random>
#include <chrono>
#include <cstdint>
#include "pcg32.h"

// Constants

const double infinity = std::numeric_limits<double>::infinity();
const double pi = 3.1415926535897932385;

// Utility Functions

inline double degrees_to_radians(double degrees)
{
    return degrees * pi / 180.0;
}

inline double random_double(pcg32 &rng)
{
    return rng.nextDouble();
}

inline double random_double(pcg32 &rng, double min, double max)
{
    return min + (max - min) * random_double(rng);
}

// Common Headers

// #include "pcg32/pcg_random.hpp"
// #include "pcg32.h"
// #include <random>
#include "color.h"
#include "hittable.h"
#include "hittable_list.h"
#include "materials/material.h"
#include "materials/lambertian.h"
#include "materials/metal.h"
#include "ray.h"
#include "vec3.h"
#include "interval.h"

#endif