//
//  FxShape.metal
//  PlugIn
//
//  Created by Apple on 10/4/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

/* FxGripShader
{
    parameters: [
        // Type 1000 is FxHueSaturationParameter in FxSimpleColorCorrectorView.h.
        // The parameter won't fit in Motion's HUD so don't display it there.
        { id: 1, type: 1000, name: "FxSimpleColorCorrector::HueSaturation",
          flags: ["customui", "dontdisplay"] },
        { id: 2, type: "float", name: "FxSimpleColorCorrector::Value", key: "value",
          default: 1.0, minimum: 0.0, maximum: 1.0, delta: 0.1 },
        { id: 3, type: "button", name: "ShowWindow", selector: "clickShowWindow" },
        { id: 4, type: "button", name: "Next Instance", selector: "clickNextInstance" },
        { id: 5, type: "button", name: "Previous Instance", selector: "clickPreviousInstance" },
        { id: 6, type: "button", name: "Close Window", selector: "clickCloseWindow" },
        { id: 7, type: "rgba", name: "Color", key: "color" },
    ],
}
*/

struct ColorCorrection {
    float   value;
    float4  color;
};

// Fragment function
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
                               texture2d<half> inputFrame [[ texture(0) ]],
                               constant ColorCorrection &correction [[ buffer(0) ]])
{
    constexpr sampler textureSampler (mag_filter::linear,
                                      min_filter::linear);
    
    // Sample the texture to obtain a color
    const half4     sample  = inputFrame.sample(textureSampler, in.texCoord);
    float4    result  = float4(sample) * correction.color;
    
    // We return the color of the texture
    return result;
}
