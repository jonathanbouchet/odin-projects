#version 100

precision mediump float;

varying vec2 fragTexCoord;
varying vec3 fragNormal;
varying vec4 fragColor;

uniform sampler2D texture0;

uniform vec3 lightDirection;
uniform vec3 lightColor;
uniform vec3 ambientColor;

void main()
{
    vec2 uv = vec2(fragTexCoord.x, 1.0 - fragTexCoord.y);
    vec4 baseColor = texture2D(texture0, uv) * fragColor;

    vec3 normal = normalize(fragNormal);
    vec3 toLight = normalize(-lightDirection);
    float brightness = max(dot(normal, toLight), 0.0);

    vec3 lighting = ambientColor + brightness * lightColor;

    gl_FragColor = vec4(baseColor.rgb * lighting, baseColor.a);
}