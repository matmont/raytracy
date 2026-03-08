#ifndef INTERVAL_H
#define INTERVAL_H
#include "ray_tracing.h"

class interval
{
public:
    double min, max;

    interval() : min(+infinity), max(-infinity) {}
    interval(double a, double b) : min(a), max(b) {}

    double size() const
    {
        return max - min;
    }

    bool contains(double x) const
    {
        return x >= min && x <= max;
    }

    bool surrounds(double x) const
    {
        return x > min && x < max;
    }

    double clamp(double x) const
    {
        if (x < min)
            return min;
        if (x > max)
            return max;
        return x;
    }
};

#endif