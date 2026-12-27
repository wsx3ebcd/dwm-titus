#version 120

uniform sampler2D texture;
uniform vec2 screenSize;
uniform vec2 mouse;
uniform float borderSize;

varying vec2 uvCoord;

void main()
{
    vec4 color = texture2D(texture, uvCoord);
    vec2 pixel = uvCoord * screenSize;
    float dash = mod(pixel.x + pixel.y, 16.0);
    if (dash > 8.0 && color.a > 0.0) {
        discard;
    }
    gl_FragColor = color;
}
