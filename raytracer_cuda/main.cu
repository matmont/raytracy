
#include "vec3.cu"
#include "ray.cu"
#include <curand_kernel.h>
#include "hittable.cu"
#include "float.h"
#include "ray_tracing.cu"

#ifndef IMAGE_WIDTH
#define IMAGE_WIDTH 1280
#endif

#ifndef ASPECT_RATIO
#define ASPECT_RATIO (16.0f / 9.0f)
#endif

#ifndef WRITE_IMG
#define WRITE_IMG 1
#endif

#ifndef MEMORY_UNIFIED
#define MEMORY_UNIFIED 1
#endif

inline double gamma_correct(double linear_num)
{
    return std::sqrt(linear_num);
}

void write_color(std::ostream &out, const vec3 &pixel_color)
{
    auto r = gamma_correct(pixel_color.x());
    auto g = gamma_correct(pixel_color.y());
    auto b = gamma_correct(pixel_color.z());

    // ensuring [0, 1]
    int rbyte = int(255.999 * r);
    int gbyte = int(255.999 * g);
    int bbyte = int(255.999 * b);

    out << rbyte << ' ' << gbyte << ' ' << bbyte << '\n';
}

#define CUDA_CHECK(expr_to_check)                          \
    do                                                     \
    {                                                      \
        cudaError_t result = expr_to_check;                \
        if (result != cudaSuccess)                         \
        {                                                  \
            fprintf(stderr,                                \
                    "CUDA Runtime Error: %s:%i:%d = %s\n", \
                    __FILE__,                              \
                    __LINE__,                              \
                    result,                                \
                    cudaGetErrorString(result));           \
        }                                                  \
    } while (0)

// __device__ bool hit_sphere(const ray &r, vec3 center, Material mat, float radius, hit_record &rec)
// {
//    }

__device__ vec3 ray_color(const ray &r, curandState *rand_state)
{
    ray current_ray = r;
    vec3 current_attenuation(1.0, 1.0, 1.0);
    for (int i = 0; i < MAX_DEPTH_RT; i++)
    {
        hit_record rec;
        vec3 target;
        if (hit_something(current_ray, 0.001, FLT_MAX, rec))
        {
            if (scatter(current_ray, rec, rand_state, target))
            {
                current_attenuation *= rec.color;
                current_ray = ray(rec.p, target);
            }
            else
            {
                return vec3(0.0, 0.0, 0.0);
            }
        }
        else
        {
            auto SKY = vec3(0.5, 0.7, 1.0);
            return current_attenuation * SKY;
        }
    }
    return vec3(0.0, 0.0, 0.0);
}

__global__ void render(vec3 *frame_buffer, int img_width, int img_height, int sampling_size, vec3 vw_top_left_pixel, vec3 vw_spacing_hor, vec3 vw_spacing_ver)
{
    int i = threadIdx.x + blockIdx.x * blockDim.x;
    int j = threadIdx.y + blockIdx.y * blockDim.y;
    if ((i >= img_width) || (j >= img_height))
        return;
    int pixel_index = j * img_width + i;
    curandState rand_state;
    curand_init(42, pixel_index, 0, &rand_state);

    vec3 col(0, 0, 0);
    point3 origin = vec3(0, 0, 0);
    auto pixel_center = vw_top_left_pixel + (i * vw_spacing_hor) + (j * vw_spacing_ver);
    for (int s = 0; s < sampling_size; s++)
    {
        auto random_displacement_x = vec3((curand_uniform(&rand_state) - 0.5f), 0, 0) * vw_spacing_hor;
        auto random_displacement_y = vec3(0, (curand_uniform(&rand_state) - 0.5f), 0) * vw_spacing_ver;
        point3 pixel_position_vw = pixel_center + random_displacement_x + random_displacement_y;
        // no need to do point - center because center is 0,0,0
        ray r(origin, pixel_position_vw);
        col += ray_color(r, &rand_state);
    }
    frame_buffer[pixel_index] = col / float(sampling_size);
}

int main()
{
    int image_width = IMAGE_WIDTH;
    float aspect_ratio = ASPECT_RATIO;
    int image_height = int(image_width / aspect_ratio);
    image_height = (image_height < 1) ? 1 : image_height;
    int num_pixels = image_width * image_height;

    // Memory Preparation
    vec3 *frame_buffer;
    size_t fb_size = num_pixels * sizeof(vec3);
#if MEMORY_UNIFIED
    CUDA_CHECK(cudaMallocManaged(&frame_buffer, fb_size));
#else
    vec3 *d_frame_buffer;
    frame_buffer = (vec3 *)malloc(fb_size);
    CUDA_CHECK(cudaMalloc(&d_frame_buffer, fb_size));
#endif
    // ViewPort setting
    vec3 camera_origin{0, 0, 0};
    vec3 focal_direction{0, 0, 1};

    float viewport_height = 2.0;
    auto viewport_width = (float(image_width) / image_height) * viewport_height;

    vec3 viewport_horizontal{viewport_width, 0, 0};
    vec3 viewport_vertical{0, viewport_height, 0};
    vec3 viewport_spacing_hor = viewport_horizontal / image_width;
    vec3 viewport_spacing_ver = viewport_vertical / image_height;
    vec3 viewport_top_left = camera_origin - (viewport_horizontal / 2) - (viewport_vertical / 2) - focal_direction;
    vec3 pixel_00_vw = viewport_top_left + (0.5 * viewport_spacing_hor) + (0.5 * viewport_spacing_ver);

    cudaMemcpyToSymbol(d_world_sphere_centers, h_world_sphere_centers, sizeof(h_world_sphere_centers));
    cudaMemcpyToSymbol(d_world_sphere_radius, h_world_sphere_radius, sizeof(h_world_sphere_radius));
    cudaMemcpyToSymbol(d_world_sphere_mats, h_world_sphere_mats, sizeof(h_world_sphere_mats));
    cudaMemcpyToSymbol(d_world_sphere_colors, h_world_sphere_colors, sizeof(h_world_sphere_colors));

    // Kernel Grid Preparation
    int win_x = 8;
    int win_y = 8;

    dim3 blocks(image_width / win_x + 1, image_height / win_y + 1);
    dim3 threads(win_x, win_y);
#if MEMORY_UNIFIED
    render<<<blocks, threads>>>(frame_buffer, image_width, image_height, SAMPLING_SIZE, pixel_00_vw, viewport_spacing_hor, viewport_spacing_ver);
#else
    render<<<blocks, threads>>>(d_frame_buffer, image_width, image_height, SAMPLING_SIZE, pixel_00_vw, viewport_spacing_hor, viewport_spacing_ver);
#endif

#if MEMORY_UNIFIED
    CUDA_CHECK(cudaDeviceSynchronize());
#else
    CUDA_CHECK(cudaMemcpy(frame_buffer, d_frame_buffer, fb_size, cudaMemcpyDefault));
#endif

#if WRITE_IMG
    // Output FB as Image
    std::cout
        << "P3\n"
        << image_width << " " << image_height << "\n255\n";
    for (int j = image_height - 1; j >= 0; j--)
    {
        for (int i = 0; i < image_width; i++)
        {
            size_t pixel_index = j * image_width + i;
            write_color(std::cout, frame_buffer[pixel_index]);
        }
    }
#endif
#if MEMORY_UNIFIED
    CUDA_CHECK(cudaFree(frame_buffer));
#else
    free(frame_buffer);
    CUDA_CHECK(cudaFree(d_frame_buffer));
#endif

    CUDA_CHECK(cudaDeviceReset());
    return 0;
}