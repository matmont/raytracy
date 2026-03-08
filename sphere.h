#ifndef SPHERE_H
#define SPHERE_H

#include "hittable.h"
class sphere : public hittable
{
private:
    point3 center;
    double radius;
    const material *mat;

public:
    sphere(point3 cen, double rad, const material *m) : center(cen), radius(std::fmax(0.0, rad)), mat(m) {}

    bool hit(const ray &r, interval ray_t, hit_record &rec) const override
    {
        vec3 oc = center - r.origin();
        auto a = dot(r.direction(), r.direction());
        auto b = -2.0 * dot(r.direction(), oc);
        auto c = dot(oc, oc) - radius * radius;
        auto discriminant = b * b - 4 * a * c;

        if (discriminant < 0)
        {
            return false;
        }

        auto root = (-b - std::sqrt(discriminant)) / (2.0 * a);
        if (!ray_t.surrounds(root))
        {
            root = (-b + std::sqrt(discriminant)) / (2.0 * a);
            if (!ray_t.surrounds(root))
                return false;
        }

        rec.t = root;
        rec.p = r.at(rec.t);
        rec.set_face_normal(r, unit_vector(rec.p - center));
        rec.mat = mat;
        return true;
    }
};

#endif
