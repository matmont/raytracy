#ifndef CAMERA_H
#define CAMERA_H

#include "hittable.h"
#include <sched.h>
#include "pcg32.h"

class camera
{
public:
    double aspect_ratio = 1.0;
    int image_width = 100;
    int samples_per_pixel = 10;
    int max_bouncing_depth = 10;

    void render(const hittable &world, bool write_img)
    {

        initialize();

        std::vector<color> framebuffer;
        framebuffer.resize(static_cast<size_t>(image_width) * image_height);

        pcg32 master_rng(42u);
        pcg32 slave_rng(master_rng.nextUInt());

        for (int j = 0; j < image_height; j++)
        {

            for (int i = 0; i < image_width; i++)
            {
                color pixel_color(0, 0, 0);
                for (int sample = 0; sample < samples_per_pixel; sample++)
                {
                    ray r = get_ray(i, j, slave_rng);
                    pixel_color += ray_color(r, world, max_bouncing_depth, slave_rng);
                }

                if (write_img)
                {
                    framebuffer[j * image_width + i] = pixel_color / samples_per_pixel;
                }
            }
        }

        if (write_img)
        {
            std::cout << "P3\n"
                      << image_width << ' ' << image_height << "\n255\n";
            for (int j = 0; j < image_height; ++j)
            {
                for (int i = 0; i < image_width; ++i)
                {
                    write_color(std::cout, framebuffer[j * image_width + i]);
                }
            }
        }
    }

private:
    int image_height;
    std::vector<int> image_height_iterator;
    std::vector<int> image_width_iterator;
    point3 center;
    point3 pixel_00_vw;
    vec3 viewport_spacing_hor;
    vec3 viewport_spacing_ver;

    ray get_ray(int pixel_i, int pixel_j, pcg32 &rng) const
    {
        auto pixel_center = pixel_00_vw + (pixel_i * viewport_spacing_hor) + (pixel_j * viewport_spacing_ver);
        auto random_displacement_x = vec3(rng.nextDouble() - 0.5, 0, 0) * viewport_spacing_hor;
        auto random_displacement_y = vec3(0, rng.nextDouble() - 0.5, 0) * viewport_spacing_ver;
        point3 pixel_position_vw = pixel_center + random_displacement_x + random_displacement_y;
        vec3 direction = pixel_position_vw - center;
        return ray(center, direction);
    }

    void initialize()
    {
        image_height = int(image_width / aspect_ratio);
        image_height = (image_height < 1) ? 1 : image_height;
        center = point3(0, 0, 0);

        // Camera Setup
        auto focal_length = 1.0;
        auto viewport_height = 2.0;
        auto viewport_width = (double(image_width) / image_height) * viewport_height;

        auto viewport_horizontal = vec3(viewport_width, 0, 0);
        auto viewport_vertical = vec3(0, -viewport_height, 0);
        viewport_spacing_hor = viewport_horizontal / image_width;
        viewport_spacing_ver = viewport_vertical / image_height;

        auto viewport_top_left = center - (viewport_horizontal / 2) - (viewport_vertical / 2) - vec3(0, 0, focal_length);
        pixel_00_vw = viewport_top_left + (0.5 * viewport_spacing_hor) + (0.5 * viewport_spacing_ver);
    }

    color ray_color(const ray &r, const hittable &world, int bouncing_depth, pcg32 &rng) const
    {
        if (bouncing_depth <= 0)
            return color(0, 0, 0);

        hit_record rec;
        interval infinity_interval(0.001, infinity);
        if (world.hit(r, infinity_interval, rec))
        {
            ray scattered;
            color attenuation;
            if (rec.mat->scatter(r, rec, attenuation, scattered, rng))
                return attenuation * ray_color(scattered, world, bouncing_depth - 1, rng);
            return color(0, 0, 0);
        }

        auto SKY = color(0.5, 0.7, 1.0);
        return SKY;
    }
};

#endif
