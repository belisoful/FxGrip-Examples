// Grade.slang
//
// Applies levels and curves. The curves arrive as a texture with one row for each curve. Grade.m has the
// command that makes Grade.metal and Grade.json.
import GripKernel;

/* FxGripShader
{
    // The curves work on the picture as it looks.
    colorSpace: { transfer: "gamma", primaries: "host" },
    parameters: [
        { id: 2, type: "histogram", name: "Levels", key: "levels", tags: ["look"] },
    ],
    // One row for each curve.
    textures: ["curves"],
}
*/

struct GradeValues
{
    float4 levels[10];
};

ConstantBuffer<GradeValues> values;
ConstantBuffer<GripTile> tile;
Texture2D<float4> source;
Texture2D<float4> curves;
RWTexture2D<float4> destination;
SamplerState bilinear;

static const int kTableWidth = 1024;

float curve(int row, float x)
{
    // The first and the last texel hold the curve's ends.
    float place = (saturate(x) * float(kTableWidth - 1) + 0.5) / float(kTableWidth);
    return curves.SampleLevel(bilinear, float2(place, (float(row) + 0.5) / 4.0), 0).r;
}

[shader("compute")]
[numthreads(8, 8, 1)]
void grade(uint3 tid : SV_DispatchThreadID)
{
    if (!gripInsideTile(tile, tid.xy))
    {
        return;
    }
    float2 pixel = gripImagePixel(tile, tid.xy);
    float4 color = source.SampleLevel(bilinear, gripTexCoord(tile, 0, pixel), 0);
    float4 level = gripLevels(color, values.levels);
    color.r = curve(1, curve(0, level.r));
    color.g = curve(2, curve(0, level.g));
    color.b = curve(3, curve(0, level.b));
    color.a = level.a;
    destination[tid.xy] = color;
}
