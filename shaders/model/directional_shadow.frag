#version 460 core

#extension GL_ARB_bindless_texture : require

#include "material.glsl"
#include "light_sources.glsl"
#include "common/alpha_test.glsl"

layout (std430, binding = 6) buffer materialsBuffer {
    Material materials[]; // per instance
};
layout (std430, binding = 7) buffer texturesBuffer {
    sampler2D textures[];
};

in vOutputs {
    vec3 position;
    vec2 texCoord;
    mat3 TBN;
    flat int instanceID;
} vOut;

uniform uint uLightIndex;

void main() {
    Material material = materials[vOut.instanceID];
    float alpha = 1;
    if (material.diffuseTexture >= 0) {
        vec4 sampled = texture(textures[material.diffuseTexture], vOut.texCoord);
        alpha = sampled.a;
    }
    AlphaTest(alpha);

    // add bias in the shadow mapping generation stage:
    // According to Arccch's comment in https://learnopengl.com/Advanced-Lighting/Shadows/Shadow-Mapping
    DirectionalShadow directionalShadow = directionalLights[uLightIndex].shadow;
    // World-space bias (meters), converted to depth units via the actual
    // shadow ortho z span. The third row of the cascade transformation
    // matrix is the gradient of depth w.r.t. world position; for this ortho
    // projection its length is exactly 1 / z_span, so the span can be
    // recovered from the matrix that is already shared with the shader.
    // (All cascades share the same z range, so matrix 0 works for every
    // cascade pass.)
    float worldBias = clamp(
        0.05 * (1.0 - dot(normalize(vOut.TBN[2]), normalize(-directionalShadow.dir))),
        0.005, 0.1
    );
    mat4 m0 = directionalShadow.transformationMatrices[0];
    float depthPerMeter = max(length(vec3(m0[0].z, m0[1].z, m0[2].z)), 1e-6);
    float bias = worldBias * depthPerMeter;
    gl_FragDepth = gl_FragCoord.z + (gl_FrontFacing ? bias : 0);
}
