#ifndef COLOR_H
#define COLOR_H

#include "vec3.h"
#include "interval.h"
#include <iostream>

using color = vec3;

inline double gamma_correct(double linear_num)
{
    return std::sqrt(linear_num);
}

void write_color(std::ostream &out, const color &pixel_color)
{
    auto r = gamma_correct(pixel_color.x());
    auto g = gamma_correct(pixel_color.y());
    auto b = gamma_correct(pixel_color.z());

    // ensuring [0, 1]
    static const interval intensity(0.000, 0.999);
    int rbyte = int(255.999 * intensity.clamp(r));
    int gbyte = int(255.999 * intensity.clamp(g));
    int bbyte = int(255.999 * intensity.clamp(b));

    out << rbyte << ' ' << gbyte << ' ' << bbyte << '\n';
}

#endif
