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
        { id: 1, type: "point", name: "FxShape::Lower Left", key: "lowerLeft", pixelUnits: true, x: 0.25, y: 0.25 },
        { id: 2, type: "point", name: "FxShape::Upper Right", key: "upperRight", pixelUnits: true, x: 0.5, y: 0.5 },
        { id: 3, type: "point", name: "FxShape::Circle Center", key: "circleCenter", pixelUnits: true, x: 0.75, y: 0.75 },
        { id: 4, type: "float", name: "FxShape::Circle Radius", key: "circleRadius",
          default: 50.0, minimum: 0.0, maximum: 4000.0, slidermin: 0.0, slidermax: 1000.0, delta: 1.0 },
    ],
    drawAreas: [
        { corners: ["lowerLeft", "upperRight"] },
        { center: "circleCenter", radius: "circleRadius" },
    ],
}
*/

struct Shapes {
    float2  lowerLeft;
    float2  upperRight;
    float2  circleCenter;
    float   circleRadius;
};

constant float  kNumCircleVertices  = 24.0;

fragment float4 fxGripShaderFragment(FxGripShaderVertexOut in [[ stage_in ]],
                                     texture2d<half> inputImage [[ texture(0) ]],
                                     constant Shapes &shapes [[ buffer(0) ]],
                                     constant FxGripShaderTile &tile [[ buffer(1) ]])
{
    constexpr sampler textureSampler (mag_filter::linear, min_filter::linear, address::clamp_to_zero);
    
    const float2    ll  = min(shapes.lowerLeft, shapes.upperRight);
    const float2    ur  = max(shapes.lowerLeft, shapes.upperRight);
    const bool  inRect  = all(in.imagePixel >= ll) && all(in.imagePixel < ur);
    
    // The circle is a polygon. Its nearest side is halfway between two of its corners.
    const float2    offset  = (in.imagePixel - shapes.circleCenter) / tile.pixelScale;
    const float     halfAngle   = M_PI_F / kNumCircleVertices;
    const float     corner  = floor(atan2(offset.y, offset.x) / (2.0 * halfAngle));
    const float     side    = (2.0 * corner + 1.0) * halfAngle;
    const bool  inCircle    = dot(offset, float2(cos(side), sin(side))) < shapes.circleRadius * cos(halfAngle);
    
    if (inRect || inCircle)
    {
        return float4(1.0, 0.5, 0.0, 1.0);
    }
    return float4(inputImage.sample(textureSampler, in.texCoord));
}
