//
//  FxTemporalBlur.metal
//  PlugIn
//
//  Created by Apple on 4/27/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

/* FxGripShader
{
    parameters: [
        { id: 1, type: "integer", name: "Temporal Width (frames)", key: "timeWidth",
          default: 1, minimum: 1, maximum: 1000, slidermin: 1, slidermax: 100, delta: 1 },
    ],
    frames: [
        { key: "nextFrame", offset: 1, offsetParameter: "timeWidth" },
        { key: "prevFrame", offset: -1, offsetParameter: "timeWidth" },
    ],
}
*/

// One frame's color at an output pixel, transparent where the frame doesn't reach
static float4 frameSample(texture2d<half> frame, constant FxGripShaderTile &tile, uint index, float2 imagePixel)
{
    constexpr sampler textureSampler (mag_filter::linear,
                                      min_filter::linear,
                                      address::clamp_to_zero);
    
    return float4(frame.sample(textureSampler, fxGripShaderTexCoord(tile, index, imagePixel)));
}

// Fragment function
fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
                                     texture2d<half> currentFrame [[ texture(0) ]],
                                     texture2d<half> nextFrame [[ texture(1) ]],
                                     texture2d<half> prevFrame [[ texture(2) ]],
                                     constant FxGripShaderTile &tile [[ buffer(1) ]])
{
    const float4 samples[3] = {
        frameSample(currentFrame, tile, 0, in.imagePixel) / 3.0,
        frameSample(nextFrame, tile, 1, in.imagePixel) / 3.0,
        frameSample(prevFrame, tile, 2, in.imagePixel) / 3.0
    };
    
    // Add the frames one over the other, each scaled by the alpha still open
    float4 result = float4(0.0);
    for (int i = 0; i < 3; i++)
    {
        result += float4(samples[i].rgb * (1.0 - result.a), samples[i].a);
    }
    return result;
}
