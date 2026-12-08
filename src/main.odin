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
	window, ctx, ok := init_window(WINDOW_WIDTH, WINDOW_HEIGHT, WINDOW_TITLE)
	if !ok do return
	defer destroy_window(window, ctx)

	program: u32
	program, ok = gl.load_shaders_source(VS_SOURCE, FS_SOURCE)
	if !ok {
		fmt.eprintln("Shaders failed to load", gl.GetError())
		return
	}
	defer gl.DeleteProgram(program)

	surface: ^sdl.Surface
	surface, ok = load_texture(TEX_SOURCE)
	if !ok do return
	defer sdl.DestroySurface(surface)

	vertices := [?]f32{
		// pos               // tex
		// front
		-0.5, -0.5,  0.5,    0.0, 0.0,
		 0.5, -0.5,  0.5,    1.0, 0.0,
		 0.5,  0.5,  0.5,    1.0, 1.0,
		-0.5,  0.5,  0.5,    0.0, 1.0,
		// back
		 0.5, -0.5, -0.5,    0.0, 0.0,
		-0.5, -0.5, -0.5,    1.0, 0.0,
		-0.5,  0.5, -0.5,    1.0, 1.0,
		 0.5,  0.5, -0.5,    0.0, 1.0,
		// left
		-0.5, -0.5, -0.5,    0.0, 0.0,
		-0.5, -0.5,  0.5,    1.0, 0.0,
		-0.5,  0.5,  0.5,    1.0, 1.0,
		-0.5,  0.5, -0.5,    0.0, 1.0,
		// right
		 0.5, -0.5,  0.5,    0.0, 0.0,
		 0.5, -0.5, -0.5,    1.0, 0.0,
		 0.5,  0.5, -0.5,    1.0, 1.0,
		 0.5,  0.5,  0.5,    0.0, 1.0,
		// top
		-0.5,  0.5,  0.5,    0.0, 0.0,
		 0.5,  0.5,  0.5,    1.0, 0.0,
		 0.5,  0.5, -0.5,    1.0, 1.0,
		-0.5,  0.5, -0.5,    0.0, 1.0,
		// bottom
		-0.5, -0.5, -0.5,    0.0, 0.0,
		 0.5, -0.5, -0.5,    1.0, 0.0,
		 0.5, -0.5,  0.5,    1.0, 1.0,
		-0.5, -0.5,  0.5,    0.0, 1.0,
	}

	indices := [?]u32{
		 0,  1,  2,   2,  3,  0, // front
		 4,  5,  6,   6,  7,  4, // back
		 8,  9, 10,  10, 11,  8, // left
		12, 13, 14,  14, 15, 12, // right
		16, 17, 18,  18, 19, 16, // top
		20, 21, 22,  22, 23, 20, // bottom
	}

	cube_positions := [?][3]f32{
		{ 0.0,  0.0,   0.0},
		{ 2.0,  5.0, -15.0},
		{-1.5, -2.2,  -2.5},
		{-3.8, -2.0, -12.3},
		{ 2.4, -0.4,  -3.5},
		{-1.7,  3.0,  -7.5},
		{ 1.3, -2.0,  -2.5},
		{ 1.5,  2.0,  -2.5},
		{ 1.5,  0.2,  -1.5},
		{-1.3,  1.0,  -1.5},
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

	texture : u32
	gl.GenTextures(1, &texture)
	gl.BindTexture(gl.TEXTURE_2D, texture)

	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE)
	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE)
	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR)
	gl.TexParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR)

	gl.TexImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, surface.w, surface.h, 0, gl.RGBA, gl.UNSIGNED_BYTE, surface.pixels)
	gl.GenerateMipmap(gl.TEXTURE_2D)

	gl.Enable(gl.DEPTH_TEST)

	for !close_window() {
		// pre-render
		w, h: i32
		sdl.GetWindowSizeInPixels(window, &w, &h)
		gl.Viewport(0, 0, w, h)

		gl.ClearColor(0.1, 0.12, 0.18, 1.0)
		gl.Clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT)

		// render
		gl.UseProgram(program)

		delta_time := f32(sdl.GetTicks()) / 1000.0

		// uniform transform
		// trans := la.MATRIX4F32_IDENTITY
		// trans = trans * la.matrix4_rotate_f32(delta_time, {0, 0, 1})
		// transformLoc := gl.GetUniformLocation(program, "transform")
		// gl.UniformMatrix4fv(transformLoc, 1, gl.FALSE, &trans[0, 0])

		view := la.MATRIX4F32_IDENTITY
		view = view * la.matrix4_translate_f32({0, 0, -3})

		projection := la.MATRIX4F32_IDENTITY
		fovy, aspect, near, far: f32
		fovy = la.to_radians(f32(45))
		aspect = f32(w) / f32(max(h, 1))
		near = 0.1
		far = 100.0
		projection = la.matrix4_perspective_f32(fovy, aspect, near, far)

		viewLoc := gl.GetUniformLocation(program, "view")
		gl.UniformMatrix4fv(viewLoc, 1, gl.FALSE, &view[0, 0])

		projectionLoc := gl.GetUniformLocation(program, "projection")
		gl.UniformMatrix4fv(projectionLoc, 1, gl.FALSE, &projection[0, 0])

		textureCoordLoc := gl.GetUniformLocation(program, "ourTexture")
		gl.Uniform1i(textureCoordLoc, 0)

		gl.ActiveTexture(gl.TEXTURE0)
		gl.BindTexture(gl.TEXTURE_2D, texture)

		gl.BindVertexArray(vao)

		for i in 0..<10 {
			model := la.MATRIX4F32_IDENTITY
			model = model * la.matrix4_translate_f32(cube_positions[i])
			model = model * la.matrix4_rotate_f32(la.to_radians(f32(20 * i)), {1, 0.3, 0.5})
			modelLoc := gl.GetUniformLocation(program, "model")
			gl.UniformMatrix4fv(modelLoc, 1, gl.FALSE, &model[0, 0])

			gl.DrawElements(gl.TRIANGLES, 36, gl.UNSIGNED_INT, nil)
		}

		// post-render
		sdl.GL_SwapWindow(window)
	}
}
