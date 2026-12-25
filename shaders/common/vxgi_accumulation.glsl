#ifndef VXGI_ACCUMULATION_GLSL_
#define VXGI_ACCUMULATION_GLSL_

vec4 Accumulate(vec4 value, vec4 newValue) {
    // Front-to-back blend for OPACITY-PREMULTIPLIED radiance (newValue.rgb
    // already carries its coverage; see vxgi/mipmap.comp). This is the form
    // used by Wicked Engine's voxel GI:
    // https://wickedengine.net/category/devblog/2017/08/30/voxel-based-global-illumination/index.html
    value.rgb += (1 - value.a) * newValue.rgb;
    value.a += (1 - value.a) * newValue.a;

    // If the radiance store is coverage-normalized instead (rgb = mean
    // radiance over solid voxels, alpha = coverage), the same step must be
    // weighted by the coverage:
    // value.rgb += (1 - value.a) * newValue.a * newValue.rgb;
    // value.a += (1 - value.a) * newValue.a;
    //
    // Mixing the two representations silently scales every partially covered
    // coarse mip sample by 1/coverage (~2^level), which both over-brightens
    // the GI and lets coarse texels that straddle thin walls leak light.

    return value;
}

#endif