#version 120

mat3  pbrCotangentFrame(vec3 N, vec3 p, vec2 uv);
vec3  pbrSrgbToLinear(vec3 c);
vec3  pbrLinearToSrgb(vec3 c);
vec3  pbrFresnelSchlick(float cosTheta, vec3 F0);
vec3  pbrFresnelSchlickRoughness(float cosTheta, vec3 F0, float roughness);
float pbrDistributionGGX(vec3 N, vec3 H, float roughness);
float pbrGeometrySmith(float NdotV, float NdotL, float roughness);
vec3  pbrCompressHighlights(vec3 c);
float pbrFogFunc(float targ, float alt);
vec3  pbrGetHazeColor(float lightArg, float air_pollution);

float getShadowing();
vec3  getClusteredLightsContribution(vec3 p, vec3 n, vec3 texel);
vec3  filter_combined(in vec3 color);

uniform vec3 fg_SunDirection;

uniform sampler2D base_color_tex;
uniform sampler2D normal_tex;
uniform sampler2D orm_tex;
uniform sampler2D emissive_tex;

uniform vec4  base_color_factor;
uniform vec3  emissive_factor;
uniform float metallic_factor;
uniform float roughness_factor;
uniform float alpha_cutoff;
uniform bool  is_blended;

uniform float visibility;
uniform float avisibility;
uniform float hazeLayerAltitude;
uniform float scattering;
uniform float terminator;
uniform float terrain_alt;
uniform float overcast;
uniform float eye_alt;
uniform float cloud_self_shading;
uniform float air_pollution;

varying vec3  vNormal;
varying vec3  vViewPos;
varying vec3  vViewUp;
varying vec2  vTexCoord;

varying vec3  vRelPos;
varying vec3  vAlsDiffuse;
varying vec3  vAlsAmbient;
varying float vYprimeAlt;
varying float vMieAngle;

const float EarthRadius = 5800000.0;
const float terminator_width = 200000.0;
const float PI = 3.14159265359;

void main()
{
    vec4 baseSample = texture2D(base_color_tex, vTexCoord);
    float alpha = baseSample.a * base_color_factor.a;

    if (alpha_cutoff >= 0.0 && alpha < alpha_cutoff)
        discard;

    vec3 baseColor = pbrSrgbToLinear(baseSample.rgb) * base_color_factor.rgb;

    vec4 orm = texture2D(orm_tex, vTexCoord);
    float ao        = clamp(orm.r, 0.0, 1.0);
    float roughness = clamp(orm.g * roughness_factor, 0.04, 1.0);
    float metallic  = clamp(orm.b * metallic_factor, 0.0, 1.0);

    vec3 geomN = normalize(vNormal);
    if (!gl_FrontFacing)
        geomN = -geomN;

    vec3 normalSample = texture2D(normal_tex, vTexCoord).xyz;
    normalSample = normalSample * (255.0 / 127.0) - (128.0 / 127.0);
    mat3 TBN = pbrCotangentFrame(geomN, vViewPos, vTexCoord);
    vec3 N = normalize(TBN * normalSample);

    vec3 V = normalize(-vViewPos);
    vec3 L = normalize(fg_SunDirection);
    vec3 H = normalize(V + L);
    vec3 up = normalize(vViewUp);

    float NdotL = max(dot(N, L), 0.0);
    float NdotV = max(dot(N, V), 1e-4);
    float VdotH = max(dot(V, H), 0.0);

    float effective_scattering = min(scattering, cloud_self_shading);
    float eShade = 1.0 - 0.9 * smoothstep(-terminator_width + terminator,
                                           terminator_width + terminator,
                                           vYprimeAlt);

    vec3 sunIrradiance = pbrSrgbToLinear(vAlsDiffuse) * PI * clamp(eShade, 0.0, 1.0);
    vec3 skyAmbLin     = pbrSrgbToLinear(vAlsAmbient);

    vec3 F0 = mix(vec3(0.04), baseColor, metallic);
    vec3 F  = pbrFresnelSchlick(VdotH, F0);
    float D = pbrDistributionGGX(N, H, roughness);
    float G = pbrGeometrySmith(NdotV, NdotL, roughness);

    vec3 specular = (D * G * F) / max(4.0 * NdotV * NdotL, 1e-4);
    vec3 kD = (vec3(1.0) - F) * (1.0 - metallic);
    vec3 diffuse = kD * baseColor / PI;

    float shadow = (NdotL > 0.0) ? getShadowing() : 1.0;
    vec3 directLighting = (diffuse + specular) * sunIrradiance * NdotL * shadow;

    float skyFactor = clamp(dot(N, up) * 0.5 + 0.5, 0.0, 1.0);
    vec3 skyColor    = skyAmbLin * 1.15;
    vec3 groundColor = skyAmbLin * vec3(0.42, 0.40, 0.38);
    vec3 hemiAmbient = mix(groundColor, skyColor, skyFactor);

    vec3 F_env = pbrFresnelSchlickRoughness(NdotV, F0, roughness);
    vec3 kD_env = (vec3(1.0) - F_env) * (1.0 - metallic);
    vec3 ambientDiffuse = kD_env * baseColor * hemiAmbient * ao;

    vec3 R = reflect(-V, N);
    float RdotUp = dot(R, up);
    float lightArg = (terminator - vYprimeAlt) / 100000.0;
    vec3 hazeSrgb = pbrGetHazeColor(lightArg, air_pollution);
    vec3 horizonLin = mix(skyAmbLin, pbrSrgbToLinear(hazeSrgb) * effective_scattering * eShade, 0.55);

    float sharp = mix(10.0, 1.2, roughness);
    float skyMix = clamp(RdotUp * sharp * 0.5 + 0.5, 0.0, 1.0);
    float horBand = exp(-abs(RdotUp) * mix(6.0, 1.5, roughness));
    vec3 envRefl = mix(groundColor * 0.9, skyColor * 1.35, skyMix);
    envRefl = mix(envRefl, horizonLin * 1.2, horBand * (1.0 - 0.5 * roughness));

    float specAO = clamp(pow(NdotV + ao, roughness * roughness) - 1.0 + ao, 0.0, 1.0);
    vec4 rr = roughness * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
    float a004 = min(rr.x * rr.x, exp2(-9.28 * NdotV)) * rr.x + rr.y;
    vec2 envAB = vec2(-1.04, 1.04) * a004 + rr.zw;
    vec3 ambientSpecular = (F0 * envAB.x + envAB.y) * envRefl * specAO;

    vec3 emissiveSample = texture2D(emissive_tex, vTexCoord).rgb;
    vec3 emissive = pbrSrgbToLinear(emissiveSample) * emissive_factor;

    vec3 linearColor = directLighting + ambientDiffuse + ambientSpecular + emissive;
    vec3 srgbColor = pbrLinearToSrgb(pbrCompressHighlights(linearColor));

    srgbColor += getClusteredLightsContribution(vViewPos, N, baseSample.rgb * base_color_factor.rgb);
    srgbColor = clamp(srgbColor, 0.0, 1.0);

    float dist = length(vRelPos);
    float delta_z = hazeLayerAltitude - eye_alt;
    float mvisibility = min(visibility, avisibility);

    if (dist > 0.04 * mvisibility && dist > 1e-4) {
        vec3 shadedFogColor = vec3(0.55, 0.67, 0.88);
        float ct = dot(vec3(0.0, 0.0, 1.0), vRelPos) / dist;
        float distance_in_layer;
        float delta_zv = 0.0;

        if (delta_z > 0.0) {
            if (ct < 0.0) {
                distance_in_layer = dist;
                delta_zv = delta_z - min(distance_in_layer, mvisibility) * ct;
            } else {
                float H_lay = dist * ct;
                distance_in_layer = (H_lay > delta_z) ? (dist / H_lay * delta_z) : dist;
                delta_zv = delta_z - min(distance_in_layer, visibility) * ct;
            }
        } else {
            float H_lay = dist * -ct;
            if (H_lay < (-delta_z)) {
                distance_in_layer = 0.0;
                delta_zv = 0.0;
            } else {
                float vAltitude = H_lay + delta_z;
                distance_in_layer = vAltitude / H_lay * dist;
                delta_zv = min(distance_in_layer, visibility) * (-ct);
            }
        }

        float transmission_arg = (dist - distance_in_layer) / max(avisibility, 1.0);
        float eqColorFactor;
        if (visibility < avisibility) {
            transmission_arg += distance_in_layer / max(visibility, 1.0);
            eqColorFactor = 1.0 - 0.1 * delta_zv / max(visibility, 1.0) - (1.0 - effective_scattering);
        } else {
            transmission_arg += distance_in_layer / max(avisibility, 1.0);
            eqColorFactor = 1.0 - 0.1 * delta_zv / max(avisibility, 1.0) - (1.0 - effective_scattering);
        }
        eqColorFactor = max(eqColorFactor, 0.2);

        float transmission = pbrFogFunc(transmission_arg, eye_alt);
        vec3 hazeColor = hazeSrgb;

        if (lightArg < 10.0) {
            float hInt = length(hazeColor);
            float mie_mag = 0.5 * (1.0 - smoothstep(150000.0, 350000.0,
                                                    terminator - sqrt(2.0 * EarthRadius * terrain_alt)));
            if (hInt > 1e-5) {
                hazeColor = hInt * ((1.0 - mie_mag) + mie_mag * vMieAngle)
                          * normalize(mix(hazeColor, vec3(0.5, 0.58, 0.65),
                                          mie_mag * (0.5 - 0.5 * vMieAngle)));
            }
        }

        float hInt = length(hazeColor);
        if (hInt > 1e-5) {
            hazeColor = hInt * normalize(mix(hazeColor, hInt * vec3(1.0),
                                             0.7 * smoothstep(5000.0, 50000.0, eye_alt)));
        }
        hazeColor.x *= 0.83;
        hazeColor.y *= 0.90;

        float fade_out = max(0.65 - 0.3 * overcast, 0.45);
        hInt = length(hazeColor);
        if (hInt > 1e-5) {
            hazeColor = hInt * normalize(mix(hazeColor, 1.5 * shadedFogColor,
                                             1.0 - smoothstep(0.25, fade_out, eShade)));
            hazeColor = hInt * normalize(mix(hazeColor, shadedFogColor,
                                             1.0 - smoothstep(0.5, 0.9, eqColorFactor)));
        }

        float minArg = (terminator + 200000.0) / 100000.0;
        float minLightInt = min(0.2, 0.16 * minArg + 0.5);
        vec3 minLight = max(minLightInt, 0.0) * vec3(0.2, 0.3, 0.4);
        hazeColor = max(hazeColor * eqColorFactor * eShade, minLight);

        srgbColor = mix(hazeColor, srgbColor, transmission);
    }

    srgbColor = filter_combined(srgbColor);

    float outAlpha = alpha;
    if (is_blended) {
        float specEnergy = max(max(ambientSpecular.r, ambientSpecular.g), ambientSpecular.b)
                         + max(max(specular.r, specular.g), specular.b) * NdotL * shadow;
        outAlpha = clamp(max(alpha, specEnergy), 0.0, 1.0);
    }

    gl_FragColor = vec4(srgbColor, outAlpha);
}
