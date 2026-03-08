#ifndef RAY_TRACING_CU
#define RAY_TRACING_CU

#ifndef MAX_DEPTH_RT
#define MAX_DEPTH_RT 50
#endif

#ifndef SAMPLING_SIZE
#define SAMPLING_SIZE 50
#endif

#define WORLD_SIZE 5

enum Material
{
    Lambertian = 0,
    Metal = 1,
};

// World
float h_world_sphere_centers[WORLD_SIZE * 3] = {
    0.0f,
    -100.5f,
    -1.0f,
    0.0f,
    0.0f,
    -1.2f,
    -1.0f,
    0.0f,
    -1.0f,
    1.0f,
    0.0f,
    -1.0f,
    0.1f,
    -0.2f,
    -0.6f,
};
float h_world_sphere_radius[WORLD_SIZE] = {
    100.0f,
    0.5f,
    0.4f,
    0.5f,
    0.1f,
};

Material h_world_sphere_mats[WORLD_SIZE] = {
    Lambertian,
    Lambertian,
    Metal,
    Metal,
    Lambertian,
};

float h_world_sphere_colors[WORLD_SIZE * 3] = {
    0.8,
    0.8,
    0.0,
    0.1,
    0.2,
    0.5,
    0.8,
    0.8,
    0.8,
    0.8,
    0.6,
    0.2,
    0.8,
    0.3,
    0.4};

__constant__ float d_world_sphere_centers[WORLD_SIZE * 3];
__constant__ float d_world_sphere_radius[WORLD_SIZE];
__constant__ Material d_world_sphere_mats[WORLD_SIZE];
__constant__ float d_world_sphere_colors[WORLD_SIZE * 3];

#endif
