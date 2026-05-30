attribute vec4 position;
uniform mat4 projection;
uniform m4 view;
uniform mat4 model;

void main() {
	gl_Position = projection * view * model * position;
}
