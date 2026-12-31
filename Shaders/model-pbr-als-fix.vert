#version 120

uniform vec3 fg_SunDirection;
uniform mat4 fg_ViewMatrix;
uniform vec3 fg_CameraWorldUp;

uniform float hazeLayerAltitude;
uniform float terminator;
uniform float terrain_alt;
uniform float avisibility;
uniform float visibility;
uniform float overcast;
uniform float ground_scattering;
uniform float moonlight;
uniform bool  flip_vertically;

varying vec3 vNormal;
varying vec3 vViewPos;
varying vec3 vViewUp;
varying vec2 vTexCoord;

varying vec3 vRelPos;
varying vec3 vAlsDiffuse;
varying vec3 vAlsAmbient;
varying float vYprimeAlt;
varying float vMieAngle;

void setupShadows(vec4 eyeSpacePos);

const float EarthRadius = 5800000.0;
const float terminator_width = 200000.0;

float alsLightFunc(float x, float a, float b, float c, float d, float e)
{
    if (x < -15.0)
        return 0.0;
    return e / pow(1.0 + a * exp(-b * (x - c)), 1.0 / d);
}

void main()
{
    vec4 ecPosition = gl_ModelViewMatrix * gl_Vertex;
    vViewPos = ecPosition.xyz;
    vNormal = normalize(gl_NormalMatrix * gl_Normal);

    vec3 wu = (fg_ViewMatrix * vec4(fg_CameraWorldUp, 0.0)).xyz;
    vViewUp = (dot(wu, wu) > 1e-6) ? normalize(wu) : normalize((gl_ModelViewMatrix * vec4(0.0, 0.0, 1.0, 0.0)).xyz);

    vTexCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    if (flip_vertically)
        vTexCoord.y = 1.0 - vTexCoord.y;

    vec4 ep = gl_ModelViewMatrixInverse * vec4(0.0, 0.0, 0.0, 1.0);
    vRelPos = gl_Vertex.xyz - ep.xyz;
    float dist = length(vRelPos);

    float vertex_alt = max(gl_Vertex.z, 100.0);
    float vert_scattering = ground_scattering
        + (1.0 - ground_scattering) * smoothstep(hazeLayerAltitude - 100.0,
                                                 hazeLayerAltitude + 100.0,
                                                 vertex_alt);

    vec3 shadedFogColor = vec3(0.55, 0.67, 0.88);
    vec3 moonLightColor = vec3(0.095, 0.095, 0.15) * moonlight;

    vec3 light_diffuse;
    vec3 light_ambient;

    if (terminator < 1000000.0) {
        vec3 lightFull = (gl_ModelViewMatrixInverse * vec4(fg_SunDirection, 0.0)).xyz;
        vec2 lh2 = lightFull.xy;
        vec3 lightHorizon = (dot(lh2, lh2) > 1e-8)
            ? normalize(vec3(lh2.x, lh2.y, 0.0))
            : vec3(1.0, 0.0, 0.0);

        float yprime = -dot(vRelPos, lightHorizon);
        vYprimeAlt = yprime - sqrt(2.0 * EarthRadius * vertex_alt);

        float earthShade = 0.6 * (1.0 - smoothstep(-terminator_width + terminator,
                                                    terminator_width + terminator,
                                                    vYprimeAlt)) + 0.4;
        float lightArg = (terminator - vYprimeAlt) / 100000.0;

        if (lightArg < 10.0 && dist > 1e-4) {
            vMieAngle = 0.5 * dot(normalize(vRelPos), normalize(lightFull)) + 0.5;
        } else {
            vMieAngle = 1.0;
        }

        light_diffuse.b = alsLightFunc(lightArg, 1.330e-05, 0.264, 3.827, 1.08e-05, 1.0);
        light_diffuse.g = alsLightFunc(lightArg, 3.931e-06, 0.264, 3.827, 7.93e-06, 1.0);
        light_diffuse.r = alsLightFunc(lightArg, 8.305e-06, 0.161, 3.827, 3.04e-05, 1.0);
        light_diffuse *= vert_scattering;

        light_ambient.r = alsLightFunc(lightArg, 0.236, 0.253, 1.073, 0.572, 0.33);
        light_ambient.g = light_ambient.r * (0.40 / 0.33);
        light_ambient.b = light_ambient.r * (0.50 / 0.33);

        if (earthShade < 0.5) {
            float ambInt = length(light_ambient);
            if (ambInt > 1e-5) {
                light_ambient = ambInt * normalize(
                    mix(light_ambient, shadedFogColor, 1.0 - smoothstep(0.4, 0.8, earthShade)));
            }
            light_ambient += moonLightColor * (1.0 - smoothstep(0.4, 0.5, earthShade));

            float diffInt = length(light_diffuse);
            if (diffInt > 1e-5) {
                light_diffuse = diffInt * normalize(
                    mix(light_diffuse, shadedFogColor, 1.0 - smoothstep(0.4, 0.7, earthShade)));
            }
        }

        vertex_alt = max(vertex_alt, hazeLayerAltitude);
        if (vertex_alt > hazeLayerAltitude) {
            if (dist > 0.8 * avisibility) {
                vertex_alt = mix(vertex_alt, hazeLayerAltitude,
                                 smoothstep(0.8 * avisibility, avisibility, dist));
                vYprimeAlt = yprime - sqrt(2.0 * EarthRadius * vertex_alt);
            }
        } else {
            vertex_alt = hazeLayerAltitude;
            vYprimeAlt = yprime - sqrt(2.0 * EarthRadius * vertex_alt);
        }
    } else {
        vMieAngle = 1.0;
        if (terminator > 3000000.0) {
            light_diffuse = vec3(1.0, 1.0, 1.0);
            light_ambient = vec3(0.33, 0.40, 0.50);
        } else {
            float lightArg = (terminator / 100000.0 - 10.0) / 20.0;
            light_diffuse.b = 0.780 + lightArg * 0.210;
            light_diffuse.g = 0.907 + lightArg * 0.091;
            light_diffuse.r = 0.904 + lightArg * 0.092;

            light_ambient.r = 0.316 + lightArg * 0.016;
            light_ambient.g = light_ambient.r * (0.40 / 0.33);
            light_ambient.b = light_ambient.r * (0.50 / 0.33);
        }
        light_diffuse *= vert_scattering;
        vYprimeAlt = -sqrt(2.0 * EarthRadius * hazeLayerAltitude);
    }

    vAlsDiffuse = max(light_diffuse, vec3(0.0));
    vAlsAmbient = max(light_ambient + gl_LightModel.ambient.rgb, vec3(0.0));

    setupShadows(ecPosition);
    gl_Position = gl_ModelViewProjectionMatrix * gl_Vertex;
}
