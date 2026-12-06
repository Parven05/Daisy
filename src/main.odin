package daisy

import "core:fmt"
import gl "vendor:OpenGL"
import sdl "vendor:sdl3"

WINDOW_TITLE :: "Daisy"
WINDOW_WIDTH :: 640
WINDOW_HEIGHT :: 480

GL_MAJOR :: 4
GL_MINOR :: 1

VS_SOURCE :: #load("../shaders/vert.glsl", string)
FS_SOURCE :: #load("../shaders/frag.glsl", string)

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

	// setup vertex data
	vertices := [?]f32{
		0.5, 0.5, 0.0,		// top right
		0.5, -0.5, 0.0,		// bottom right
		-0.5, -0.5, 0.0,	// bottom left
		-0.5, 0.5, 0.0,		// top left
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

	gl.VertexAttribPointer(0, 3, gl.FLOAT, gl.FALSE, 3 * size_of(f32), 0)
	gl.EnableVertexAttribArray(0)

	gl.BindBuffer(gl.ARRAY_BUFFER, 0)
	gl.BindVertexArray(0)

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
		gl.BindVertexArray(vao)
		gl.DrawElements(gl.TRIANGLES, 6, gl.UNSIGNED_INT, nil)

		// draw
		sdl.GL_SwapWindow(window)
	}
}
