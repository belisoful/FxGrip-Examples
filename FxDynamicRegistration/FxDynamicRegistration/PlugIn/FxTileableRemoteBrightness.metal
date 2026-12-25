//
//  FxTileableRemoteBrightness.metal
//  PlugIn
//
//  Create by Apple on 01/12/17.
//  Copyright © 2018-2023 Apple Inc. All rights reserved.

/* FxGripShader
{
    parameters: [
        { id: 1, type: "float", name: "Brightness", key: "brightness",
          default: 1.0, minimum: 0.0, maximum: 100.0, slidermin: 0.0, slidermax: 10.0, delta: 0.1 },
        { id: 2, type: "menu", name: "Presets", selector: "managePreset", default: 0,
          items: ["Custom", "-", "Fade to Black", "Fade from Black", "Dip to Black", "Dip to White"] },
    ],
}
*/

struct BrightnessUniforms {
    float brightness;
};

// Fragment function
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
                               texture2d<half> colorTexture [[ texture(0) ]],
                               constant BrightnessUniforms &uniforms [[ buffer(0) ]])
{
    constexpr sampler textureSampler (mag_filter::linear,
                                      min_filter::linear);
    
    // Sample the texture to obtain a color
    half4 colorSample = colorTexture.sample(textureSampler, in.texCoord);
    if (colorSample.a != 0.0)
    {
        colorSample.rgb = colorSample.rgb / colorSample.a;
    }
    else
    {
        colorSample = half4(0.0);
    }
    const half hBrightness = static_cast<half>(uniforms.brightness);
    colorSample.rgb = colorSample.rgb * hBrightness * colorSample.a;
    
    // We return the color of the texture
    return float4(colorSample);
}
