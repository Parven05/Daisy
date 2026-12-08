package daisy

import "core:fmt"
import la "core:math/linalg"
import gl "vendor:OpenGL"
import sdl "vendor:sdl3"

WINDOW_TITLE :: "Daisy"
WINDOW_WIDTH :: 840
WINDOW_HEIGHT :: 840
GL_MAJOR :: 4
GL_MINOR :: 1
VS_SOURCE :: #load("../shaders/vert.glsl", string)
FS_SOURCE :: #load("../shaders/frag.glsl", string)
TEX_SOURCE :: "assets/textures/daisy.jpg"

main :: proc() {
	// window
	window, ctx, ok := init_window(WINDOW_WIDTH, WINDOW_HEIGHT, WINDOW_TITLE)
	if !ok do return
	defer destroy_window(window, ctx)

	// shader
	program: u32
	program, ok = gl.load_shaders_source(VS_SOURCE, FS_SOURCE)
	if !ok {
		fmt.eprintln("Shaders failed to load", gl.GetError())
		return
	}
	defer gl.DeleteProgram(program)

	// texture
	surface: ^sdl.Surface
	surface, ok = load_texture(TEX_SOURCE)
	if !ok do return
	defer sdl.DestroySurface(surface)

	// input
	vertices := [?]f32{
		// pos				// tex
		0.5, 0.5, 0.0,		1.0, 1.0,
		0.5, -0.5, 0.0,		1.0, 0.0,
		-0.5, -0.5, 0.0,	0.0, 0.0,
		-0.5, 0.5, 0.0,		0.0, 1.0,
	}

	indices := [?]u32{
		0, 1, 3,
		1, 2, 3,
	}

	vao, vbo, ebo: u32
	gl.GenVertexArrays(1, &vao)
	gl.GenBuffers(1, &vbo)
	gl.GenBuffers(1, &ebo)
	defer gl.DeleteVertexArrays(1, &vao)
	defer gl.DeleteBuffers(1, &vbo)
	defer gl.DeleteBuffers(1, &ebo)

	gl.BindVertexArray(vao)

	gl.BindBuffer(gl.ARRAY_BUFFER, vbo)
	gl.BufferData(gl.ARRAY_BUFFER, size_of(vertices), &vertices,  gl.STATIC_DRAW)

	gl.BindBuffer(gl.ELEMENT_ARRAY_BUFFER, ebo)
	gl.BufferData(gl.ELEMENT_ARRAY_BUFFER, size_of(indices), &indices, gl.STATIC_DRAW)

	// position
	stride : i32 = 5 * size_of(f32)
	gl.VertexAttribPointer(0, 3, gl.FLOAT, gl.FALSE, stride, 0)
	gl.EnableVertexAttribArray(0)

	// texture
	gl.VertexAttribPointer(1, 2, gl.FLOAT, gl.FALSE, stride, 3 * size_of(f32))
	gl.EnableVertexAttribArray(1)

	gl.BindBuffer(gl.ARRAY_BUFFER, 0)
	gl.BindVertexArray(0)

	// setup texture
	texture : u32
	gl.GenTextures(1, &texture)
	gl.BindTexture(gl.TEXTURE_2D, texture)

	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR)
	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR)

	gl.TexImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, surface.w, surface.h, 0, gl.RGBA, gl.UNSIGNED_BYTE, surface.pixels)
	gl.GenerateMipmap(gl.TEXTURE_2D)

	for !close_window() {
		// pre-render
		w, h: i32
		sdl.GetWindowSizeInPixels(window, &w, &h)
		gl.Viewport(0, 0, w, h)

		gl.ClearColor(0.1, 0.12, 0.18, 1.0)
		gl.Clear(gl.COLOR_BUFFER_BIT)

		// render
		gl.UseProgram(program)

		delta_time := f32(sdl.GetTicks()) / 1000.0

		// uniform transform
		trans := la.MATRIX4F32_IDENTITY
		trans = trans * la.matrix4_rotate_f32(delta_time, {0, 0, 1})
		transformLoc := gl.GetUniformLocation(program, "transform")
		gl.UniformMatrix4fv(transformLoc, 1, gl.FALSE, &trans[0, 0])

		// uniform texture
		textureCoordLoc := gl.GetUniformLocation(program, "ourTexture")
		gl.Uniform1i(textureCoordLoc, 0)

		gl.ActiveTexture(gl.TEXTURE0)
		gl.BindTexture(gl.TEXTURE_2D, texture)

		gl.BindVertexArray(vao)
		gl.DrawElements(gl.TRIANGLES, 6, gl.UNSIGNED_INT, nil)

		// post-render
		sdl.GL_SwapWindow(window)
	}
}
