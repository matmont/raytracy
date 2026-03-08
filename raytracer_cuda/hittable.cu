#include "vec3.cu"
#include "ray.cu"
#include "ray_tracing.cu"

class hit_record
{
public:
    double t;
    point3 p;
    vec3 normal;
    Material mat;
    vec3 color;
    bool front_face;
    __device__ void set_face_normal(const ray &r, const vec3 &outward_normal)
    {
        front_face = dot(r.direction(), outward_normal) < 0;
        normal = front_face ? outward_normal : -outward_normal;
    }
};

__device__ bool hit_sphere(const ray &r, vec3 center, Material mat, float radius, vec3 sph_color, hit_record &rec, float min, float max)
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
    if (root > max || root < min)
    {
        root = (-b + std::sqrt(discriminant)) / (2.0 * a);
        if (root > max || root < min)
            return false;
    }

    rec.t = root;
    rec.p = r.at(rec.t);
    rec.set_face_normal(r, unit_vector(rec.p - center));
    rec.mat = mat;
    rec.color = sph_color;

    return true;
}

__device__ bool hit_something(const ray &r, float min, float max, hit_record &rec)
{
    bool hit_anything = false;
    float closest_so_far = max;
    hit_record tmp_rec;

    for (int i = 0; i < WORLD_SIZE; i++)
    {
        vec3 sph_center{d_world_sphere_centers[i * 3 + 0], d_world_sphere_centers[i * 3 + 1], d_world_sphere_centers[i * 3 + 2]};
        float sph_rad = d_world_sphere_radius[i];
        Material mat = d_world_sphere_mats[i];
        vec3 sph_color(d_world_sphere_colors[i * 3 + 0], d_world_sphere_colors[i * 3 + 1], d_world_sphere_colors[i * 3 + 2]);
        if (hit_sphere(r, sph_center, mat, sph_rad, sph_color, tmp_rec, min, closest_so_far))
        {
            hit_anything = true;
            closest_so_far = tmp_rec.t;
            rec = tmp_rec;
        }
    }

    return hit_anything;
}

__device__ bool scatter(ray &ray_in, hit_record &rec, curandState *rand_state, vec3 &target_direction)
{
    switch (rec.mat)
    {
    case Lambertian:
        target_direction = rec.normal + random_unit_vector(rand_state);
        return true;
    case Metal:
        target_direction = reflect(ray_in.direction(), rec.normal);
        return true;
    default:
        return false;
    };

    return false;
}