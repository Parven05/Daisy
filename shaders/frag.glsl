#version 330 core

in vec2 TexCoord;

uniform sampler2D ourTexture;

out vec4 FragColor;

const int RADIUS = 10;

vec3 kuwahara(vec2 uv, int radius)
{
    float r = float(radius);
    vec2 texelSize = 1.0 / vec2(textureSize(ourTexture, 0));

    vec2 regionOffset[4];
    regionOffset[0] = vec2(-r, -r);
    regionOffset[1] = vec2( 0.0, -r);
    regionOffset[2] = vec2(-r,  0.0);
    regionOffset[3] = vec2( 0.0,  0.0);

    vec3 avg[4];
    vec3 var[4];
    float pixelCount = (r + 1.0) * (r + 1.0);

    for (int region = 0; region < 4; region++)
    {
        avg[region] = vec3(0.0);
        var[region] = vec3(0.0);

        for (int x = 0; x <= radius; x++)
        {
            for (int y = 0; y <= radius; y++)
            {
                vec2 offset = regionOffset[region] + vec2(float(x), float(y));
                vec2 sampleUV = uv + offset * texelSize;
                vec3 color = texture(ourTexture, sampleUV).rgb;

                avg[region] += color;
                var[region] += color * color;
            }
        }

        avg[region] /= pixelCount;
        var[region] = abs(var[region] / pixelCount - avg[region] * avg[region]);
    }

    float bestValue = 999999.0;
    vec3 bestColor = vec3(0.0);

    for (int i = 0; i < 4; i++)
    {
        float sumVariance = var[i].r + var[i].g + var[i].b;
        if (sumVariance < bestValue)
        {
            bestValue = sumVariance;
            bestColor = avg[i];
        }
    }

    return bestColor;
}

void main()
{
    FragColor = vec4(kuwahara(TexCoord, RADIUS), 1.0);
}
