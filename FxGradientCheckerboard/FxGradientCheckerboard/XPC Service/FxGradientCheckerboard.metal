//
//  FxGradientCheckerboard.metal
//  PlugIn
//
//  Created by Apple on 3/20/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

/* FxGripShader
{
    parameters: [
        { id: 1, type: "float", name: "Cell Size", key: "checkerSize",
          default: 80.0, minimum: 1.0, maximum: 1000.0, slidermin: 1.0, slidermax: 1000.0, delta: 1.0 },
        { id: 2, type: "rgba", name: "Color 1", key: "color1",
          default: { red: 1.0, green: 0.0, blue: 0.0, alpha: 1.0 } },
        { id: 5, type: "toggle", name: "Use Gradient for Color 2", key: "useGradient",
          default: false, selector: "manageUseGradient" },
        { id: 3, type: "rgba", name: "Color 2", key: "color2",
          default: { red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0 } },
        { id: 4, type: "gradient", name: "Gradient", key: "gradient", flags: "disabled",
          gradientsamples: 256, gradientdepth: "float" },
        { id: 6, type: "point", name: "Image Origin", key: "imageOrigin" },
        { id: 7, type: "point", name: "Image Size", key: "imageSize" },
    ],
}
*/

struct Checkerboard {
    float   checkerSize;
    float4  color1;
    float4  color2;
    bool    useGradient;
    float2  imageOrigin;
    float2  imageSize;
};

// Frament function
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[ stage_in ]],
                                     constant Checkerboard &board [[ buffer(0) ]],
                                     constant FxGripShaderTile &tile [[ buffer(1) ]],
                                     texture2d<half> gradient [[ texture(0) ]])
{
    float2 texCoord = in.imagePixel - board.imageOrigin;
    int2 cell = int2(floor(texCoord / (board.checkerSize * tile.pixelScale)));
    int2 mods = cell % 2;
    float4 result = float4(board.color2.rgb * board.color2.a, board.color2.a);
    if (board.useGradient)
    {
        constexpr sampler textureSampler (mag_filter::linear, min_filter::linear);
        result = float4(gradient.sample(textureSampler, float2(texCoord.x / board.imageSize.x, 0.5)));
    }
    if (mods.x == mods.y)
    {
        result = float4(board.color1.rgb * board.color1.a, board.color1.a);
    }
    
    return result;
}
