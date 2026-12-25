//
//  FxBrightnessAnalysis.metal
//  PlugIn
//
//  Create by Apple on 01/12/17.
//  Copyright © 2018-2023 Apple Inc. All rights reserved.
//

/* FxGripShader
{
    colorSpace: { transfer: "gamma" },
    parameters: [
        { id: 2, type: "float", name: "Desired Brightness", key: "brightness",
          default: 0.5, minimum: 0.0, maximum: 10.0, slidermin: 0.0, slidermax: 10.0, delta: 1.0 },
        { id: 1, type: "button", name: "Start Analysis", selector: "clickStartAnalysis" },
        { id: 4, type: "toggle", name: "Backwards Analysis", default: false },
        { id: 5, type: "menu", name: "Analysis Location", items: ["GPU", "CPU"], default: 1 },
        { id: 6, type: "toggle", name: "Analyze Image Well", default: false, selector: "manageImageWell" },
        { id: 7, type: "imageref", name: "Image Well", flags: "hidden" },
        { id: 8, type: "rgba", name: "RGB to Luminance", key: "rgbToLuminance" },
        { id: 9, type: "rgb", name: "Luminance to RGB", key: "luminanceToRGB" },
    ],
}
*/

struct BrightnessEqualization {
    float   brightness;
    float4  rgbToLuminance;
    float3  luminanceToRGB;
};

// Fragment function
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
                               texture2d<half> colorTexture [[ texture(0) ]],
                               constant BrightnessEqualization &equalization [[ buffer(0) ]])
{
    constexpr sampler textureSampler (mag_filter::linear,
                                      min_filter::linear);
    
    // Sample the texture to obtain a color
    float4 colorSample = float4(colorTexture.sample(textureSampler, in.texCoord));
    if (colorSample.a != 0.0)
    {
        colorSample.rgb = colorSample.rgb / colorSample.a;
    }
    else
    {
        colorSample = float4(0.0);
    }
    
    // Increase the luminance as requested
    float luminance = dot(equalization.rgbToLuminance, colorSample);
    colorSample.rgb += luminance * (equalization.brightness - 1.0) * equalization.luminanceToRGB;
    
    colorSample.rgb *= colorSample.a;
    
    // We return the color of the texture
    return colorSample;
}
