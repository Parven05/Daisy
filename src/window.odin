package daisy

import sdl "vendor:sdl3"
import gl "vendor:OpenGL"
import "core:fmt"

init_window :: proc(width, height: i32, title: cstring) -> (window: ^sdl.Window, ctx: sdl.GLContext, ok: bool) {
	if !sdl.Init({.VIDEO}) {
		fmt.eprintln("SDL3 failed to initialize:", sdl.GetError())
		return
	}

	sdl.GL_SetAttribute(.CONTEXT_MAJOR_VERSION, GL_MAJOR)
	sdl.GL_SetAttribute(.CONTEXT_MINOR_VERSION, GL_MINOR)
	sdl.GL_SetAttribute(.CONTEXT_PROFILE_MASK, i32(sdl.GL_CONTEXT_PROFILE_CORE))

	window = sdl.CreateWindow(title, width, height, {.OPENGL, .RESIZABLE})
	if window == nil {
		fmt.eprintln("SDL3 Window failed to create:", sdl.GetError())
		sdl.Quit()
		return
	}

	ctx = sdl.GL_CreateContext(window)
	if ctx == nil {
		fmt.eprintln("SDL3 Context failed to create:", sdl.GetError())
		sdl.Quit()
		return
	}

	gl.load_up_to(GL_MAJOR, GL_MINOR, gl_set_proc_address)

	fmt.println("GL version:", gl.GetString(gl.VERSION))

	ok = true
	return
}

close_window :: proc() -> bool {
	event: sdl.Event
		for sdl.PollEvent(&event) {
			#partial switch event.type {
			case .QUIT:
				return true
			case .KEY_DOWN:
				if event.key.key == sdl.K_ESCAPE {
					return true
				}
			}
		}

	return false
}

destroy_window :: proc(window: ^sdl.Window, ctx: sdl.GLContext) {
	sdl.GL_DestroyContext(ctx)
	sdl.DestroyWindow(window)
	sdl.Quit()
}

gl_set_proc_address :: proc(p: rawptr, name: cstring) {
	(^rawptr)(p)^ = rawptr(sdl.GL_GetProcAddress(name))
}
