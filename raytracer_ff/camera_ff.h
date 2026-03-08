#ifndef CAMERA_FF_H
#define CAMERA_FF_H

#include "../hittable.h"
#include <ff/ff.hpp>
#include <ff/parallel_for.hpp>
#include <ff/utils.hpp>
#include <mutex>

#ifndef NUM_WORKERS
#define NUM_WORKERS 12
#endif

#ifndef FF_ROW_BLOCK
#define FF_ROW_BLOCK 0
#endif

std::mutex rng_mutex;

class camera_ff
{
public:
    double aspect_ratio = 1.0;
    int image_width = 100;
    int samples_per_pixel = 10;
    int max_bouncing_depth = 10;

    void render(const hittable &world, bool write_img)
    {
        initialize();

        ff::ParallelFor pf(NUM_WORKERS);
        std::vector<color> framebuffer;
        framebuffer.resize(image_width * image_height);

        const long grain = std::max<long>(0, FF_ROW_BLOCK);

        pcg32 master_rng(42);
        master_rng.nextUInt();

        auto get_slave_seed = [&]()
        {
            const std::lock_guard<std::mutex> lock(rng_mutex);
            auto seed = master_rng.nextUInt();
            return seed;
        };

        pf.parallel_for(0, image_height, 1, grain, [&](int j)
                        {
            static thread_local pcg32 slave_rng(get_slave_seed());

            for (int i = 0; i < image_width; ++i)
            {
                color pixel_color(0, 0, 0);
                for (int sample = 0; sample < samples_per_pixel; ++sample)
                {
                    ray r = get_ray(i, j, slave_rng);
                    pixel_color += ray_color(r, world, max_bouncing_depth, slave_rng);
                }

                framebuffer[j * image_width + i] = pixel_color / samples_per_pixel;
            } });

        if (write_img)
        {
            std::cout << "P3\n"
                      << image_width << ' ' << image_height << "\n255\n";
            for (int j = 0; j < image_height; ++j)
            {
                for (int i = 0; i < image_width; ++i)
                {
                    write_color(std::cout, framebuffer[static_cast<size_t>(j) * image_width + i]);
                }
            }
        }

#ifdef TRACE_FASTFLOW
        if (WRITE_IMG)
        {
            pf.ffStats(std::clog);
        }
        else
        {
            pf.ffStats(std::cout);
        }
#endif
    }

private:
    int image_height = 0;
    point3 center;
    point3 pixel_00_vw;
    vec3 viewport_spacing_hor;
    vec3 viewport_spacing_ver;

    ray get_ray(int pixel_i, int pixel_j, pcg32 &rng) const
    {
        auto randomX = rng.nextDouble() - 0.5;
        auto randomY = rng.nextDouble() - 0.5;
        auto pixel_center = pixel_00_vw + (pixel_i * viewport_spacing_hor) + (pixel_j * viewport_spacing_ver);
        auto random_displacement_x = vec3(randomX, 0, 0) * viewport_spacing_hor;
        auto random_displacement_y = vec3(0, randomY, 0) * viewport_spacing_ver;
        point3 pixel_position_vw = pixel_center + random_displacement_x + random_displacement_y;
        vec3 direction = pixel_position_vw - center;
        return ray(center, direction);
    }

    void initialize()
    {
        image_height = int(image_width / aspect_ratio);
        image_height = (image_height < 1) ? 1 : image_height;
        center = point3(0, 0, 0);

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
