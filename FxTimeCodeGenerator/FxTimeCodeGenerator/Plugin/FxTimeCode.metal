//
//  FxTimeCode.metal
//  FxTimeCodeGenerator
//
//  Created by Apple on 5/29/24.
//  Copyright © 2024 Apple Inc. All rights reserved.
//

/* FxGripShader
{
    colorSpace: { transfer: "gamma" },
    parameters: [
        { id: 1, type: "font", name: "Font", default: "Menlo", flags: "notanimatable" },
        { id: 2, type: "rgba", name: "Font Color",
          default: { red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0 } },
        { id: 5, type: "rgba", name: "Background Color", key: "backgroundColor",
          default: { red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0 } },
        { id: 3, type: "float", name: "Font Size",
          default: 100.0, minimum: 8.0, maximum: 256.0, delta: 1.0 },
        { id: 4, type: "point", name: "Location", key: "location",
          default: { x: 0.5, y: 0.33333333333333333 } },
        { id: 8, type: "rgba", name: "Input Rectangle", key: "inputRect" },
        { id: 9, type: "rgba", name: "Text Rectangle", key: "textRect" },
        { id: 10, type: "gradient", name: "Text", key: "text" },
    ],
}
*/

struct TimeCode {
    float4  backgroundColor;
    float4  inputRect;      // left, bottom, width, height in pixels
    float4  textRect;
};

// Fragment function
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
                               texture2d<half> input [[ texture(0) ]],
                               texture2d<half> text [[ texture(1) ]],
                               constant TimeCode &timeCode [[ buffer(0) ]])
{
    constexpr sampler textureSampler (mag_filter::linear,
                                      min_filter::linear);
    
    float2 textCoord = (in.imagePixel - timeCode.textRect.xy) / timeCode.textRect.zw;
    if (all(textCoord >= 0.0) && all(textCoord < 1.0))
    {
        // Put the text over the background color
        float4 background = timeCode.backgroundColor;
        background.rgb *= background.a * background.a;
        float4 textSample = float4(text.sample(textureSampler, textCoord));
        return textSample + background * (1.0 - textSample.a);
    }
    
    if (timeCode.inputRect.z == 0.0)
    {
        return float4(0.0);
    }
    
    return float4(input.sample(textureSampler, (in.imagePixel - timeCode.inputRect.xy) / timeCode.inputRect.zw));
}
