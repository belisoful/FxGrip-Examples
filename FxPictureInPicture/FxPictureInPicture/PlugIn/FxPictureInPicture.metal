//
//  FxPictureInPicture
//  PlugIn
//
//  Created by Apple on 4/27/18.
//  Copyright © 2019-2023 Apple Inc. All rights reserved.
//

/* FxGripShader
{
    parameters: [
        { id: 1, type: "imageref", name: "Image", key: "overlayFrame" },
        { id: 2, type: "point", name: "Location", key: "location",
          x: 0.3333333333333333, y: 0.6666666666666666 },
        { id: 3, type: "percent", name: "Scale", key: "scale",
          default: 0.25, minimum: 0.0, maximum: 0.6666666666666666,
          slidermin: 0.0, slidermax: 0.6666666666666666, delta: 0.1 },
    ],
    placements: [
        { image: "overlayFrame", position: "location", scale: "scale" },
    ],
}
*/

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[stage_in]],
                               texture2d<half> inputFrame [[ texture(0) ]],
                               texture2d<half> overlayFrame [[ texture(1) ]],
                               constant FxGripShaderTile &tile [[ buffer(1) ]])
{
    constexpr sampler textureSampler (mag_filter::linear,
                                      min_filter::linear);
    
    constexpr sampler frameSampler (mag_filter::linear,
                                    min_filter::linear,
                                    address::clamp_to_zero);
    
    // Sample the texture to obtain a color, transparent where the overlay extends past the frame
    float4  result  = float4(inputFrame.sample(frameSampler, in.texCoord));
    
    // Composite the overlay where it covers this pixel. The small offset keeps rounding from
    // deciding which side a pixel is on when its center lies on the edge.
    const float2    overlayCoord    = fxGripShaderTexCoord(tile, 1, in.imagePixel);
    const float2    edgeCoord       = overlayCoord + 1.0e-6;
    if (all(edgeCoord >= 0.0) && all(edgeCoord < 1.0))
    {
        const float4    overlay = float4(overlayFrame.sample(textureSampler, overlayCoord));
        result = overlay + result * (1.0 - overlay.a);
    }
    
    // We return the color of the texture
    return result;
}
