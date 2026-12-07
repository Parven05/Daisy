package daisy

import "core:fmt"
import "core:math"
import gl "vendor:OpenGL"
import sdl "vendor:sdl3"
import img "vendor:sdl3/image"

WINDOW_TITLE :: "Daisy"
WINDOW_WIDTH :: 640
WINDOW_HEIGHT :: 640
GL_MAJOR :: 4
GL_MINOR :: 1
VS_SOURCE :: #load("../shaders/vert.glsl", string)
FS_SOURCE :: #load("../shaders/frag.glsl", string)
TEX_SOURCE :: "assets/textures/daisy.jpg"

gl_set_proc_address :: proc(p: rawptr, name: cstring) {
	(^rawptr)(p)^ = rawptr(sdl.GL_GetProcAddress(name))
}

main :: proc() {
	if !sdl.Init({.VIDEO}) {
		fmt.eprintln("SDL3 failed to initialize:", sdl.GetError())
		return
	}
	defer sdl.Quit()

	sdl.GL_SetAttribute(.CONTEXT_MAJOR_VERSION, GL_MAJOR)
	sdl.GL_SetAttribute(.CONTEXT_MINOR_VERSION, GL_MINOR)
	sdl.GL_SetAttribute(.CONTEXT_PROFILE_MASK, i32(sdl.GL_CONTEXT_PROFILE_CORE))

	// setup window
	window := sdl.CreateWindow(WINDOW_TITLE, WINDOW_WIDTH, WINDOW_HEIGHT, {.OPENGL, .RESIZABLE})
	if window == nil {
		fmt.eprintln(sdl.GetError())
		return
	}
	defer sdl.DestroyWindow(window)

	ctx := sdl.GL_CreateContext(window)
	if ctx == nil {
		fmt.eprintln("Context failed to create:", sdl.GetError())
		return
	}
	defer sdl.GL_DestroyContext(ctx)

	gl.load_up_to(GL_MAJOR, GL_MINOR, gl_set_proc_address)

	fmt.println("GL version:", gl.GetString(gl.VERSION))

	// load shader source
	program, ok := gl.load_shaders_source(VS_SOURCE, FS_SOURCE)
	if !ok {
		fmt.eprintln("Shaders failed to load", gl.GetError())
		return
	}

	// load & convert texture
	loaded := img.Load(TEX_SOURCE)
	if loaded == nil {
		fmt.eprintfln("Failed to load image", sdl.GetError())
		return
	}
	defer sdl.DestroySurface(loaded)

	surface := sdl.ConvertSurface(loaded, .RGBA32)
	if surface == nil {
		fmt.eprintfln("Surface failed to convert", sdl.GetError())
		return
	}
	defer sdl.DestroySurface(surface)
	sdl.FlipSurface(surface, .VERTICAL)

	// setup vertex data
	vertices := [?]f32{
		// positions		// tex coords
		1.0, 1.0, 0.0,		1.0, 1.0,
		1.0, -1.0, 0.0,		1.0, 0.0,
		-1.0, -1.0, 0.0,	0.0, 0.0,
		-1.0, 1.0, 0.0,		0.0, 1.0,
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

	running := true
	for running {
		event: sdl.Event
		for sdl.PollEvent(&event) {
			#partial switch event.type {
			case .QUIT:
				running = false
			case .KEY_DOWN:
				if event.key.key == sdl.K_ESCAPE {
					running = false
				}
			}
		}

		// render
		w, h: i32
		sdl.GetWindowSizeInPixels(window, &w, &h)
		gl.Viewport(0, 0, w, h)

		gl.ClearColor(0.1, 0.12, 0.18, 1.0)
		gl.Clear(gl.COLOR_BUFFER_BIT)

		gl.UseProgram(program)

		timevalue := f32(sdl.GetTicks()) / 1000.0
		greenvalue := math.sin(timevalue) / 2.0 + 0.5

		vertexColorLocation := gl.GetUniformLocation(program, "ourColor")
		textureCoordLocation := gl.GetUniformLocation(program, "ourTexture")

		gl.Uniform4f(vertexColorLocation, 0.0, greenvalue, 0.0, 1.0)
		gl.Uniform1i(textureCoordLocation, 0)

		// render loop
		gl.ActiveTexture(gl.TEXTURE0)
		gl.BindTexture(gl.TEXTURE_2D, texture)
		gl.BindVertexArray(vao)
		gl.DrawElements(gl.TRIANGLES, 6, gl.UNSIGNED_INT, nil)

		sdl.GL_SwapWindow(window)
	}
}
