#version 120

const float PBR_PI = 3.14159265359;

mat3 pbrCotangentFrame(vec3 N, vec3 p, vec2 uv)
{
    vec3 dp1 = dFdx(p);
    vec3 dp2 = dFdy(p);
    vec2 duv1 = dFdx(uv);
    vec2 duv2 = dFdy(uv);

    vec3 dp2perp = cross(dp2, N);
    vec3 dp1perp = cross(N, dp1);

    vec3 T = dp2perp * duv1.x + dp1perp * duv2.x;
    vec3 B = dp2perp * duv1.y + dp1perp * duv2.y;

    float maxsqr = max(dot(T, T), dot(B, B));
    if (maxsqr > 1e-12) {
        float invmax = inversesqrt(maxsqr);
        T *= invmax;
        B *= invmax;
        return mat3(T, B, N);
    }

    vec3 up = abs(N.z) < 0.999 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
    T = normalize(cross(up, N));
    B = cross(N, T);
    return mat3(T, B, N);
}

vec3 pbrSrgbToLinear(vec3 c)
{
    c = max(c, vec3(0.0));
    vec3 lo = c / 12.92;
    vec3 hi = pow((c + 0.055) / 1.055, vec3(2.4));
    return mix(lo, hi, step(vec3(0.04045), c));
}

vec3 pbrLinearToSrgb(vec3 c)
{
    c = clamp(c, vec3(0.0), vec3(1.0));
    vec3 lo = c * 12.92;
    vec3 hi = 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055;
    return mix(lo, hi, step(vec3(0.0031308), c));
}

float pbrPow5(float x)
{
    float x2 = x * x;
    return x2 * x2 * x;
}

vec3 pbrFresnelSchlick(float cosTheta, vec3 F0)
{
    cosTheta = clamp(cosTheta, 0.0, 1.0);
    return F0 + (vec3(1.0) - F0) * pbrPow5(1.0 - cosTheta);
}

vec3 pbrFresnelSchlickRoughness(float cosTheta, vec3 F0, float roughness)
{
    cosTheta = clamp(cosTheta, 0.0, 1.0);
    return F0 + (max(vec3(1.0 - roughness), F0) - F0) * pbrPow5(1.0 - cosTheta);
}

float pbrDistributionGGX(vec3 N, vec3 H, float roughness)
{
    float a = roughness * roughness;
    float a2 = a * a;
    float NdotH = max(dot(N, H), 0.0);
    float denom = NdotH * NdotH * (a2 - 1.0) + 1.0;
    denom = denom * denom * PBR_PI;
    return a2 / max(denom, 1e-6);
}

float pbrGeometrySchlickGGX(float NdotX, float roughness)
{
    float r = roughness + 1.0;
    float k = (r * r) / 8.0;
    return NdotX / max(NdotX * (1.0 - k) + k, 1e-6);
}

float pbrGeometrySmith(float NdotV, float NdotL, float roughness)
{
    return pbrGeometrySchlickGGX(NdotV, roughness)
         * pbrGeometrySchlickGGX(NdotL, roughness);
}

vec3 pbrCompressHighlights(vec3 c)
{
    c = max(c, vec3(0.0));
    const float knee = 0.85;
    vec3 over = max(c - vec3(knee), vec3(0.0));
    vec3 compressed = vec3(knee) + (1.0 - knee) * (over / (over + vec3(1.0 - knee)));
    return mix(c, compressed, step(vec3(knee), c));
}

float pbrFogFunc(float targ, float alt)
{
    targ = 1.25 * targ * smoothstep(0.04, 0.06, targ);
    if (alt < 30000.0) {
        return exp(-targ - targ * targ * targ * targ);
    } else if (alt < 50000.0) {
        float fade_mix = (alt - 30000.0) / 20000.0;
        float t2 = targ * targ;
        float t4 = t2 * t2;
        return fade_mix * exp(-t2 - t4) + (1.0 - fade_mix) * exp(-targ - t4);
    } else {
        float t2 = targ * targ;
        return exp(-t2 - t2 * t2);
    }
}

float pbrLightCurve(float x, float a, float b, float c, float d, float e)
{
    x = x - 0.5;
    if (x > 30.0)  return e;
    if (x < -15.0) return 0.0;
    return e / pow(1.0 + a * exp(-b * (x - c)), 1.0 / d);
}

vec3 pbrGetHazeColor(float lightArg, float air_pollution)
{
    vec3 hc;
    hc.r = pbrLightCurve(lightArg, 8.305e-06, 0.161, 4.827 - 3.0 * air_pollution, 3.04e-05, 1.0);
    hc.g = pbrLightCurve(lightArg, 3.931e-06, 0.264, 3.827,                       7.93e-06, 1.0);
    hc.b = pbrLightCurve(lightArg, 1.330e-05, 0.264, 1.527 + 2.0 * air_pollution, 1.08e-05, 1.0);
    return hc;
}
