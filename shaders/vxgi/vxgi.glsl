#ifndef VXGI_VXGI_GLSL_
#define VXGI_VXGI_GLSL_

#include "light_sources.glsl"
#include "common/vxgi_accumulation.glsl"

const vec3 CONE_DIRECTIONS[6] = vec3[]
( 
    vec3(0, 0, 1),
    vec3(0, 0.866025,0.5),
    vec3(0.823639, 0.267617, 0.5),
    vec3(0.509037, -0.700629, 0.5),
    vec3(-0.509037, -0.700629, 0.5),
    vec3(-0.823639, 0.267617, 0.5)
);

const float CONE_WEIGHTS[6] = float[](0.25, 0.15, 0.15, 0.15, 0.15, 0.15);

vec3 PositionToTexCoord(vec3 position, vec3 worldMinCorner, float worldSize) {
    return (position - worldMinCorner) / worldSize;
}

vec4 ConeTracing(
    vec3 origin, vec3 normal, vec3 direction, float aperture,
    float stepSize, float offset, float maxT,
    uint voxelResolution, vec3 worldMinCorner, float worldSize, sampler3D radianceMap
) {
    float voxelCellSize = worldSize / voxelResolution;
    float t = offset * voxelCellSize;
    vec4 color = vec4(0); // color and occlusion
    float cosTheta = max(dot(direction, normal), 0.0);
    float normalL1 = abs(normal.x) + abs(normal.y) + abs(normal.z);

    while (color.a < 1 && t < maxT) {
        float diameter = 2 * t * tan(aperture / 2);
        float level1 = log2(max(diameter / worldSize * voxelResolution, 1));
        float planeClearance = voxelCellSize + t * cosTheta;
        float level2 = floor(log2(max(
            planeClearance * 1.1 / (voxelCellSize * normalL1), 1.0)));
        float level = min(level1, level2);

        vec3 position = origin + normal * voxelCellSize + t * direction;
        vec3 texCoord = PositionToTexCoord(position, worldMinCorner, worldSize);
        if (any(lessThan(texCoord, vec3(0))) || any(greaterThan(texCoord, vec3(1)))) {
            break;
        }
        vec4 sampled = textureLod(radianceMap, texCoord, level);
        color = Accumulate(color, sampled);

        t += stepSize * diameter;
    }

    return color;
}

struct VXGIConfig {
    bool on;
    bool directLightingOn;
    bool indirectDiffuseLightingOn;
    bool indirectSpecularLightingOn;
    float stepSize;
    float diffuseOffset;
    float diffuseMaxT;
    float specularAperture;
    float specularOffset;
    float specularMaxT;
    uint voxelResolution;
    vec3 worldMinCorner;
    float worldSize;
    sampler3D radianceMap;
};

vec3 VXGI(
    vec3 position, vec3 directLighting,

    vec3 albedo, float metallic, float roughness,
    vec3 normal, vec3 viewDirection,

    VXGIConfig config
) {
    normal = normalize(normal);
    viewDirection = normalize(viewDirection);
    vec3 up = (abs(normal.y) > 1 - 1e-6) ? vec3(1, 0, 0) : vec3(0, 1, 0);
    vec3 T = normalize(cross(up, normal));
    vec3 B = normalize(cross(normal, T));
    mat3 TBN = mat3(T, B, normal);
    const float PI = radians(180);

    vec3 indirectDiffuse = vec3(0);

    for (int i = 0; i < 6; i++) {
        vec3 lightDirection = normalize(TBN * CONE_DIRECTIONS[i]);
        vec3 halfway = normalize(viewDirection + lightDirection);

        vec3 f0 = mix(vec3(0.04), albedo, metallic);
        vec3 F = FresnelSchlick(halfway, viewDirection, f0);
        vec3 kd = (vec3(1.0) - F) * (1.0 - metallic);

        indirectDiffuse += ConeTracing(
            position, TBN[2], lightDirection, radians(60),
            config.stepSize, config.diffuseOffset, config.diffuseMaxT,
            config.voxelResolution, config.worldMinCorner, config.worldSize, config.radianceMap
        ).rgb * CONE_WEIGHTS[i] * albedo / PI * kd;
    }

    vec3 indirectSpecular = vec3(0);

    {
        vec3 lightDirection = normalize(reflect(-viewDirection, normal));

        vec3 f0 = mix(vec3(0.04), albedo, metallic);

        // Cone tracing already integrates the incoming radiance over a cone.
        // Multiplying it by the Cook-Torrance NDF again would double count the
        // specular lobe and make low-roughness dielectrics (like foliage)
        // explode into metallic-looking highlights. Only apply the Fresnel
        // term (and the visibility term) here.
        vec3 F = FresnelSchlickRoughness(normal, viewDirection, f0, roughness);
        float visibility = GeometrySmithIBL(
            normal, viewDirection, lightDirection, roughness);

        indirectSpecular = ConeTracing(
            position, TBN[2], lightDirection, config.specularAperture,
            config.stepSize, config.specularOffset, config.specularMaxT,
            config.voxelResolution, config.worldMinCorner, config.worldSize, config.radianceMap
        ).rgb * F * visibility;
    }

    vec3 color = vec3(0);
    if (config.directLightingOn) color += directLighting;
    if (config.indirectDiffuseLightingOn) color += indirectDiffuse;
    if (config.indirectSpecularLightingOn) color += indirectSpecular;
    return color;
}

#endif
