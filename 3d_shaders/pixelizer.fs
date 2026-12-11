#version 330

in vec2 fragTexCoord;
in vec4 fragColor;

uniform sampler2D texture0;
uniform vec4 colDiffuse;

uniform float renderWidth;
uniform float renderHeight;
uniform float pixelWidth;
uniform float pixelHeight;

out vec4 finalColor;

void main()
{
    float dx = pixelWidth * (1.0 / renderWidth);
    float dy = pixelHeight * (1.0 / renderHeight);
    vec2 coord = vec2(dx * floor(fragTexCoord.x / dx), dy * floor(fragTexCoord.y / dy));
    finalColor = texture(texture0, coord) * colDiffuse * fragColor;
}
